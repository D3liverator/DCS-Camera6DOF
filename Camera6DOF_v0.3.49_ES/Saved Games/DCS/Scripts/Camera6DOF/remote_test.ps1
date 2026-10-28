# Camera6DOF (Deliverator): prueba del control remoto sin Touch Portal.
# Envia ordenes al mod por UDP (127.0.0.1) y muestra el estado que publica cada instancia de DCS.
# Se arranca con Camera6DOF-RemoteTest.cmd. No toca ningun archivo; cierra Touch Portal (o su plugin) antes,
# porque los dos escuchan el estado en el mismo puerto.
param([string]$Ports = '47713,47714', [int]$NotifyPort = 47700)
# (los puertos llegan como texto "47713,47714": con -File PowerShell no convierte listas)
$PortList = @($Ports -split '[,; ]+' | Where-Object { $_ -ne '' } | ForEach-Object { [int]$_ })

$ErrorActionPreference = 'Stop'
try {
    $ep = New-Object System.Net.IPEndPoint([System.Net.IPAddress]::Loopback, $NotifyPort)
    $udp = New-Object System.Net.Sockets.UdpClient($ep)
} catch {
    Write-Host ('No se pudo escuchar en 127.0.0.1:' + $NotifyPort + ' (' + $_.Exception.Message + ').')
    Write-Host 'Seguramente el plugin de Touch Portal ya lo esta usando: cierra Touch Portal y vuelve a probar.'
    exit 1
}
# En Windows, enviar a un puerto sin nadie escuchando hace fallar el siguiente Receive: se desactiva ese aviso
try { [void]$udp.Client.IOControl(-1744830452, [byte[]](0, 0, 0, 0), $null) } catch {}

$keys = [ordered]@{
    't' = @('track', 'tap', 'seguimiento on/off');        'l' = @('level', 'tap', 'nivelado on/off')
    'z' = @('autozoom', 'tap', 'zoom automatico on/off');  'c' = @('shake', 'tap', 'camara en mano on/off')
    'b' = @('boost_move', 'tap', 'boost traslacion');      'g' = @('boost_turn', 'tap', 'boost giro')
    'w' = @('move_up', 'tap', 'vel. traslacion +');        's' = @('move_down', 'tap', 'vel. traslacion -')
    'e' = @('turn_up', 'tap', 'vel. giro +');              'd' = @('turn_down', 'tap', 'vel. giro -')
    'r' = @('speed_reset', 'tap', 'velocidades del archivo')
    '1' = @('view_f2', 'tap', 'vista F2');                 '2' = @('view_object', 'tap', 'vista Ctrl der.+F2')
    '3' = @('view_free', 'tap', 'vista F11');              'n' = @('aircraft_next', 'tap', 'avion siguiente')
    'p' = @('aircraft_prev', 'tap', 'avion anterior');     'k' = @('bm_save', 'tap', 'guardar marcador')
    'j' = @('bm_next', 'tap', 'marcador siguiente');       'h' = @('bm_prev', 'tap', 'marcador anterior')
    'x' = @('bm_delete', 'tap', 'borrar marcador (pulsa x dos veces)')
    'i' = @('instance_switch', 'tap', 'pasar el foco a la otra instancia')
}
$state = @{}
$target = 0
$events = New-Object System.Collections.Generic.List[string]
$hold = $null
$delArm = [DateTime]::MinValue

function Note([string]$m) {
    $events.Add((Get-Date -Format 'HH:mm:ss') + '  ' + $m)
    while ($events.Count -gt 8) { $events.RemoveAt(0) }
}
function Send([string]$name, [string]$op) {
    $ms = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
    $b = [Text.Encoding]::ASCII.GetBytes(('C6R1 {0} {1} {2}' -f $ms, $name, $op))
    try { [void]$udp.Send($b, $b.Length, '127.0.0.1', $PortList[$target]) } catch { Note ('error al enviar: ' + $_.Exception.Message) }
}
function Draw {
    $w = [Math]::Max(40, [Console]::WindowWidth - 1)
    $lines = New-Object System.Collections.Generic.List[string]
    $lines.Add('Camera6DOF - prueba del control remoto   (estado en 127.0.0.1:' + $NotifyPort + ')')
    $lines.Add('')
    for ($i = 0; $i -lt $PortList.Count; $i++) {
        $p = $PortList[$i]; $mark = $(if ($i -eq $target) { '>>' } else { '  ' })
        $s = $state[$p]
        if ($null -eq $s) { $lines.Add(('{0} [{1}] puerto {2}: sin noticias (DCS cerrado, en el menu o sin el mod v0.3.27)' -f $mark, ($i + 1), $p)); continue }
        $age = ((Get-Date) - $s.t).TotalSeconds
        $kv = $s.kv
        $on = $(if ($kv['mission'] -eq '1' -and $age -lt 3) { 'EN MISION' } elseif ($kv['mission'] -eq '0') { 'sin mision' } else { ('sin noticias hace {0:N0} s' -f $age) })
        $lines.Add(('{0} [{1}] puerto {2}: {3}  {4}  vista={5}  v{6}' -f $mark, ($i + 1), $p, $kv['inst'], $on, $kv['view'], $kv['ver']))
        $lines.Add(('        seguimiento={0} nivelado={1} boost tras/giro={2}/{3} autozoom={4} en mano={5}  vel={6} m/s, {7} grados/s' -f `
            $kv['track'], $kv['level'], $kv['boost_move'], $kv['boost_turn'], $kv['autozoom'], $kv['shake'], $kv['speed_move'], $kv['speed_turn']))
        $dec = { param($t) try { [Uri]::UnescapeDataString([string]$t) } catch { [string]$t } }
        $lines.Add(('        marcador {0} {1} | grupo {2} {3} | aviso: {4}' -f $kv['bm'], (& $dec $kv['bm_name']), $kv['grp'], (& $dec $kv['grp_name']), (& $dec $kv['msg'])))
    }
    $lines.Add('')
    $lines.Add('Teclas (las ordenes van a la instancia marcada con >>; Tab o o = cambiar de instancia, q = salir):')
    $row = ''
    foreach ($k in $keys.Keys) {
        $cell = ('{0} {1}' -f $k, $keys[$k][2])
        if ($row.Length + $cell.Length + 3 -gt $w) { $lines.Add('  ' + $row); $row = '' }
        $row += $cell.PadRight(32)
    }
    if ($row -ne '') { $lines.Add('  ' + $row) }
    $lines.Add('  m mantener "vel. traslacion +" 2 s (prueba de down/up)')
    $lines.Add('')
    $lines.Add('Ultimos sucesos:')
    foreach ($e in $events) { $lines.Add('  ' + $e) }
    [Console]::SetCursorPosition(0, 0)
    foreach ($l in $lines) { if ($l.Length -gt $w) { $l = $l.Substring(0, $w) }; [Console]::Write($l.PadRight($w) + "`n") }
    for ($j = 0; $j -lt 3; $j++) { [Console]::Write(''.PadRight($w) + "`n") }
}

Clear-Host
try { [Console]::CursorVisible = $false } catch {}
Note ('ordenes a 127.0.0.1:' + ($PortList -join ' / ') + ' (instancia 1 / 2)')
foreach ($p in $PortList) { $b = [Text.Encoding]::ASCII.GetBytes(('C6R1 {0} ping tap' -f [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds())); try { [void]$udp.Send($b, $b.Length, '127.0.0.1', $p) } catch {} }
$nextDraw = [DateTime]::MinValue
try {
    while ($true) {
        while ($udp.Available -gt 0) {
            $from = New-Object System.Net.IPEndPoint([System.Net.IPAddress]::Any, 0)
            try { $data = [Text.Encoding]::ASCII.GetString($udp.Receive([ref]$from)) } catch { break }
            if ($data -match '^C6S1 (\d+) (.*)$') {
                $p = [int]$Matches[1]; $kv = @{}
                foreach ($pair in ($Matches[2] -split ' ')) { $a = $pair -split '=', 2; if ($a.Count -eq 2) { $kv[$a[0]] = $a[1] } }
                $old = $state[$p]
                if ($null -eq $old -or $old.kv['mission'] -ne $kv['mission']) { Note ('puerto {0} ({1}): mision={2}' -f $p, $kv['inst'], $kv['mission']) }
                if ($PortList -notcontains $p) { Note ('estado de un puerto que no esta en la lista: ' + $p) }
                $state[$p] = @{ t = Get-Date; kv = $kv }
            }
        }
        if ($null -ne $hold) {
            $now = Get-Date
            if ($now -ge $hold.until) { Send $hold.name 'up'; Note ('-> ' + $hold.name + ' up'); $hold = $null }
            elseif ($now -ge $hold.next) { Send $hold.name 'down'; $hold.next = $now.AddMilliseconds(500) }
        }
        while ([Console]::KeyAvailable) {
            $k = [Console]::ReadKey($true)
            $c = [string]$k.KeyChar
            $c = $c.ToLower()
            if ($c -eq 'q') { return }
            if ($k.Key -eq 'Tab' -or $c -eq 'o') { $target = ($target + 1) % $PortList.Count; Note ('instancia destino: ' + ($target + 1) + ' (puerto ' + $PortList[$target] + ')'); continue }
            if ($c -eq 'm') {
                $hold = @{ name = 'move_up'; until = (Get-Date).AddSeconds(2); next = (Get-Date) }
                Note '-> move_up down (2 s, repitiendo cada 0.5 s)'; continue
            }
            if ($keys.Contains($c)) {
                if ($c -eq 'x' -and ((Get-Date) - $delArm).TotalSeconds -gt 2) { $delArm = Get-Date; Note 'pulsa x otra vez para borrar el marcador'; continue }
                $delArm = [DateTime]::MinValue
                $a = $keys[$c]
                Send $a[0] $a[1]
                Note ('-> instancia ' + ($target + 1) + ': ' + $a[2] + ' (' + $a[0] + ')')
            }
        }
        if ((Get-Date) -ge $nextDraw) { Draw; $nextDraw = (Get-Date).AddMilliseconds(200) }
        Start-Sleep -Milliseconds 15
    }
} finally {
    if ($null -ne $hold) { Send $hold.name 'up' }
    $udp.Close()
    try { [Console]::CursorVisible = $true } catch {}
}
