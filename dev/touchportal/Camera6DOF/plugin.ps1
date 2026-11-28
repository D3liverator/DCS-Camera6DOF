# Camera6DOF (Deliverator): plugin de Touch Portal para el mod Camera6DOF de DCS World.
# Se puede redistribuir citando la autoría; no se permite su uso comercial sin contacto previo con el autor.
#
# Touch Portal lo arranca solo (entry.tp). Hace de puente entre Touch Portal (TCP 127.0.0.1:12136, JSON por líneas)
# y el mod (UDP en 127.0.0.1): manda las órdenes de los botones al puerto de órdenes de cada instancia de DCS
# (por defecto 47713 y 47714) y recibe el estado que publican en el puerto 47700, que convierte en estados de Touch Portal.
# No necesita instalar nada: es PowerShell de Windows. Registro en %TEMP%\Camera6DOF_TouchPortal.log.
param([string]$TpHost = '127.0.0.1', [int]$TpPort = 12136, [string]$LogPath = '')

$ErrorActionPreference = 'Stop'
$PluginId = 'camera6dof'
if ($LogPath -eq '') { $LogPath = Join-Path $env:TEMP 'Camera6DOF_TouchPortal.log' }
try { if ((Test-Path -LiteralPath $LogPath) -and (Get-Item -LiteralPath $LogPath).Length -gt 1MB) { Remove-Item -LiteralPath $LogPath } } catch {}

function Log([string]$m) {
    try { Add-Content -LiteralPath $LogPath -Value ((Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') + '  ' + $m) -Encoding UTF8 } catch {}
}
# Texto sin acentos y en minúsculas: las opciones de Touch Portal se comparan así
function Fold([string]$s) {
    if ($null -eq $s) { return '' }
    $d = $s.Normalize([Text.NormalizationForm]::FormD)
    $sb = New-Object System.Text.StringBuilder
    foreach ($ch in $d.ToCharArray()) {
        if ([Globalization.CharUnicodeInfo]::GetUnicodeCategory($ch) -ne [Globalization.UnicodeCategory]::NonSpacingMark) { [void]$sb.Append($ch) }
    }
    return $sb.ToString().ToLowerInvariant().Trim()
}

# Opciones de las acciones (entry.tp) -> órdenes del mod, y textos de los estados: tablas.ps1, generado por dev/touchportal/gen.py
# (en inglés; también entiende los textos en español de las páginas hechas con el plugin anterior)
. (Join-Path $PSScriptRoot 'tablas.ps1')
$TOGGLES = @('track', 'sticky', 'take_track', 'level', 'boost_move', 'boost_turn', 'autozoom', 'group_fit', 'shake', 'orbit', 'rt_play', 'rt_loop', 'dof_follow', 'dof_osd', 'dof_focus_on')
$TEXTKEYS = @('rt', 'bm_name', 'grp_name', 'msg', 'tgt', 'tgt_type', 'veh', 'veh_unit', 'veh_type', 'nxt', 'prv', 'bmv_next', 'bmv_prev', 'cam', 'sel_ac', 'sel_vw', 'sel_bm', 'sel_ac_prev', 'sel_ac_next', 'sel_vw_prev', 'sel_vw_next', 'sel_bm_prev', 'sel_bm_next', 'dof_prof', 'dof_src', 'dof_prof_sel', 'dof_sel', 'dof_tgt', 'dof_sel_prev', 'dof_sel_next', 'dof_prof_prev', 'dof_prof_next', 'rt_prev', 'rt_next')
# carpeta de Saved Games de cada instancia (para pasarle el foco): la que publica el mod o, si aun no se sabe, la de los ajustes
$Folders = @('DCS', '')
$NamesPath = Join-Path $env:TEMP 'Camera6DOF_TouchPortal_names.txt'
$Learned = @('', '')
try { $l = @(Get-Content -LiteralPath $NamesPath -Encoding UTF8 -ErrorAction Stop); for ($j = 0; $j -lt 2 -and $j -lt $l.Count; $j++) { $Learned[$j] = [string]$l[$j] } } catch {}
$SwitchTrigger = Join-Path $env:TEMP 'Camera6DOF_switch.trigger'
$SwitchAlive = Join-Path $env:TEMP 'Camera6DOF_switch.alive'
# ventana de DCS activa (la publica el vigilante Camera6DOF-SwitchHelper.cmd): con «Destino = ventana de DCS activa» = Sí,
# al hacer clic con el raton en una instancia de DCS esa pasa a ser el destino de los botones
$FocusPath = Join-Path $env:TEMP 'Camera6DOF_focus.txt'
$FollowFocus = $true
$AutoSwitcher = $true      # arrancar el vigilante de cambio de ventana (switch_instance.ps1, va con el plugin) si no esta en marcha
$SwitcherOn = $false
$nextSwitcher = [DateTime]::MinValue
$switcherLaunch = [DateTime]::MinValue
$FocusInst = -2          # -2 = sin datos, -1 = otra ventana (no DCS), 0 / 1 = instancia
$focusSeen = ''
$nextFocus = [DateTime]::MinValue
$switchCount = 0

$Ports = @(47713, 47714)
$NotifyPort = 47700
$Target = 0
$inst = @{}            # índice de instancia -> @{ t = última noticia; kv = clave=valor del último estado }
$holds = @{}           # 'orden|puerto' -> @{ cmd; port; next } (órdenes mantenidas: se repite 'down' cada 0.5 s)
$cache = @{}           # id de estado -> último valor enviado a Touch Portal
$quit = $false
$dirty = $true         # v42: los estados de Touch Portal solo se recalculan cuando algo ha cambiado (y, por si acaso, cada 0,5 s)
$lastRaw = @('', '')
$hinted = $false
$stat = @{ tpIn = 0; sent = 0; rx1 = 0; rx2 = 0; rxOther = 0; errs = 0 }   # contadores para el registro

# ---------------------------------------------------------------------------- UDP con el mod
$udp = $null
function Open-Udp {
    if ($null -ne $script:udp) { try { $script:udp.Close() } catch {} }
    $script:udp = $null
    try {
        $ep = New-Object System.Net.IPEndPoint([System.Net.IPAddress]::Loopback, $NotifyPort)
        $script:udp = New-Object System.Net.Sockets.UdpClient($ep)
        # en Windows, enviar a un puerto sin nadie escuchando (DCS cerrado) haría fallar el siguiente Receive
        try { [void]$script:udp.Client.IOControl(-1744830452, [byte[]](0, 0, 0, 0), $null) } catch {}
        Log ('escuchando el estado del mod en 127.0.0.1:' + $NotifyPort + '; órdenes a ' + ($Ports -join ' / '))
    } catch {
        Log ('ERROR: no se pudo escuchar en 127.0.0.1:' + $NotifyPort + ' (' + $_.Exception.Message + '). ¿Está abierta la prueba Camera6DOF-RemoteTest?')
        # se envían las órdenes igualmente, sin recibir estado
        $script:udp = New-Object System.Net.Sockets.UdpClient
        try { [void]$script:udp.Client.IOControl(-1744830452, [byte[]](0, 0, 0, 0), $null) } catch {}
    }
}
function Send-Mod([int]$port, [string]$cmd, [string]$op, [switch]$Quiet) {
    if (-not $Quiet) { Log ('-> DCS 127.0.0.1:' + $port + '  ' + $cmd + ' ' + $op) }
    $stat.sent++
    $ms = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
    $b = [Text.Encoding]::ASCII.GetBytes(('C6R1 {0} {1} {2}' -f $ms, $cmd, $op))
    try { [void]$udp.Send($b, $b.Length, '127.0.0.1', $port) } catch { Log ('error al enviar a ' + $port + ': ' + $_.Exception.Message) }
}
function Read-Mod {
    while ($true) {
        try { if ($udp.Available -le 0) { return } } catch { return }
        $from = New-Object System.Net.IPEndPoint([System.Net.IPAddress]::Any, 0)
        try { $data = [Text.Encoding]::ASCII.GetString($udp.Receive([ref]$from)) }
        catch { if ($stat.errs++ -lt 20) { Log ('error al recibir el estado: ' + $_.Exception.Message) }; return }
        if ($data -match '^C6E1 (\d+) tpbtn ([1-8]) ([01])$') { Fire-TpBtn ([int]$Matches[1]) ([int]$Matches[2]) ($Matches[3] -eq '1'); continue }
        if ($data -notmatch '^C6S1 (\d+) (.*)$') { if ($stat.errs++ -lt 20) { Log ('estado no valido: ' + $data.Substring(0, [Math]::Min(80, $data.Length))) }; continue }
        $p = [int]$Matches[1]
        $i = -1
        for ($j = 0; $j -lt $Ports.Count; $j++) { if ([int]$Ports[$j] -eq $p) { $i = $j } }
        if ($i -lt 0) { if ($stat.rxOther++ -lt 5) { Log ('estado de un puerto que no esta en los ajustes: ' + $p + ' (puertos: ' + ($Ports -join ' / ') + ')') }; continue }
        if ($i -eq 0) { $stat.rx1++ } else { $stat.rx2++ }
        if ($lastRaw[$i] -cne $Matches[2]) { $lastRaw[$i] = $Matches[2]; $script:dirty = $true }
        $kv = @{}
        foreach ($pair in ($Matches[2] -split ' ')) {
            $a = $pair -split '=', 2
            if ($a.Count -eq 2) {
                $v = $a[1]
                if ($TEXTKEYS -contains $a[0]) { try { $v = [Uri]::UnescapeDataString($v) } catch {} }   # textos codificados %XX (UTF-8)
                $kv[$a[0]] = $v
            }
        }
        $old = $inst[$i]
        if ($null -eq $old -or $old.kv['mission'] -ne $kv['mission']) { Log ('instancia ' + ($i + 1) + ' (' + $kv['inst'] + ', puerto ' + $p + '): mision=' + $kv['mission'] + ' v' + $kv['ver']) }
        $inst[$i] = @{ t = Get-Date; kv = $kv }
        if ($kv['inst'] -and $Learned[$i] -ne $kv['inst']) {
            $Learned[$i] = [string]$kv['inst']
            try { Set-Content -LiteralPath $NamesPath -Value $Learned -Encoding UTF8 } catch {}
            Log ('instancia ' + ($i + 1) + ': carpeta de Saved Games = ' + $kv['inst'])
        }
    }
}

# v30: botón del mando para Touch Portal (tp_buttons del mod). El evento salta cuando cambia el estado interno ev_tpbtn:
# «N: Pressed» al pulsar y «N: Released» al soltar. Con dos instancias de DCS las dos leen el mismo mando: lo mismo de la otra
# instancia en menos de 0,5 s no se repite.
$TpBtnLast = @{}
function Fire-TpBtn([int]$port, [int]$n, [bool]$down) {
    $v = [string]$n + ': ' + $(if ($down) { 'Pressed' } else { 'Released' })
    $now = Get-Date
    $prev = $TpBtnLast[$v]
    if ($null -ne $prev -and $prev.port -ne $port -and ($now - $prev.t).TotalSeconds -lt 0.5) { return }
    $TpBtnLast[$v] = @{ port = $port; t = $now }
    Log ('boton del mando para Touch Portal (puerto ' + $port + '): ' + $v)
    if ($null -ne $ns) { Tp-Send @{ type = 'stateUpdate'; id = ($PluginId + '.ev_tpbtn'); value = $v }; $cache['ev_tpbtn'] = $v }
}

# ---------------------------------------------------------------------------- Touch Portal
$tcp = $null; $ns = $null
$dec = [Text.Encoding]::UTF8.GetDecoder()
$rbuf = New-Object byte[] 65536
$cbuf = New-Object char[] 65536
$pending = New-Object System.Text.StringBuilder

function Tp-Send($obj) {
    $json = ConvertTo-Json -InputObject $obj -Compress -Depth 6
    $b = [Text.Encoding]::UTF8.GetBytes($json + "`n")
    $ns.Write($b, 0, $b.Length)
}
function Set-State([string]$id, [string]$value) {
    if ($cache.ContainsKey($id) -and $cache[$id] -ceq $value) { return $false }
    $cache[$id] = $value
    Tp-Send @{ type = 'stateUpdate'; id = ($PluginId + '.' + $id); value = $value }
    return $true
}
# datos On/Off, de estado y de vista: cada cambio se publica tambien en el estado interno ev_<dato> como
# «<instancia>: <valor>», que es el que escuchan los eventos (un evento por dato, con la instancia en el desplegable)
$CHOICEKEYS = @('status', 'view', 'track', 'sticky', 'take_track', 'level', 'boost_move', 'boost_turn', 'autozoom', 'group_fit', 'shake', 'orbit', 'view_free', 'view_object', 'view_external', 'view_orbit_free', 'dof_focus_on', 'rt_play', 'rt_loop')
function Set-Field([string]$g, [string]$k, [string]$value) {
    if ((Set-State ($g + '.' + $k) $value) -and $CHOICEKEYS -contains $k) {
        Tp-Send @{ type = 'stateUpdate'; id = ($PluginId + '.ev_' + $k); value = ($GROUPNAME[$g] + ': ' + $value) }
    }
}
function Read-Tp {
    if ($tcp.Client.Poll(0, [System.Net.Sockets.SelectMode]::SelectRead) -and $tcp.Client.Available -eq 0) { throw 'Touch Portal ha cerrado la conexión' }
    while ($ns.DataAvailable) {
        $n = $ns.Read($rbuf, 0, $rbuf.Length)
        if ($n -le 0) { throw 'Touch Portal ha cerrado la conexión' }
        $cn = $dec.GetChars($rbuf, 0, $n, $cbuf, 0)
        [void]$pending.Append($cbuf, 0, $cn)
    }
    while ($true) {
        $s = $pending.ToString()
        $i = $s.IndexOf("`n")
        if ($i -lt 0) { break }
        [void]$pending.Remove(0, $i + 1)
        $line = $s.Substring(0, $i).Trim()
        if ($line -ne '') {
            try { On-Message ($line | ConvertFrom-Json) } catch { Log ('ERROR al procesar "' + $line.Substring(0, [Math]::Min(200, $line.Length)) + '": ' + $_.Exception.Message) }
        }
    }
}

function Apply-Settings($list) {
    if ($null -eq $list) { return }
    $changed = $false
    foreach ($item in $list) {
        foreach ($prop in $item.PSObject.Properties) {
            $n = Fold $prop.Name; $v = 0
            if ($n -like '*folder*' -or $n -like 'carpeta*') {
                $f = ([string]$prop.Value).Trim()
                $k = $(if ($n -like '*instance 2*' -or $n -like '*instancia 2*') { 1 } else { 0 })
                if ($Folders[$k] -ne $f) { $Folders[$k] = $f; $changed = $true }
                continue
            }
            if ($n -like 'start the window switcher*') {
                $as = -not (@('no', '0', 'false', 'off') -contains (Fold ([string]$prop.Value)))
                if ($AutoSwitcher -ne $as) { $script:AutoSwitcher = $as; $changed = $true }
                continue
            }
            if ($n -like 'target follows*' -or $n -like 'destino*') {
                $ff = -not (@('no', '0', 'false', 'off') -contains (Fold ([string]$prop.Value)))
                if ($FollowFocus -ne $ff) { $script:FollowFocus = $ff; $changed = $true }
                continue
            }
            if (-not [int]::TryParse([string]$prop.Value, [ref]$v) -or $v -lt 1024 -or $v -gt 65535) { continue }
            if (($n -like '*instance 1*' -or $n -like '*instancia 1*') -and $Ports[0] -ne $v) { $script:Ports[0] = $v; $changed = $true }
            elseif (($n -like '*instance 2*' -or $n -like '*instancia 2*') -and $Ports[1] -ne $v) { $script:Ports[1] = $v; $changed = $true }
            elseif (($n -like 'state*' -or $n -like '*estado*') -and $NotifyPort -ne $v) { $script:NotifyPort = $v; $script:udpReopen = $true; $changed = $true }
        }
    }
    if ($changed) { $script:inst = @{}; $script:lastRaw = @('', ''); $script:dirty = $true; $script:focusSeen = ''; Log ('ajustes: órdenes a ' + ($Ports -join ' / ') + ', estado en ' + $NotifyPort + '; destino = ventana activa: ' + $FollowFocus + '; arrancar el vigilante: ' + $AutoSwitcher + '; carpetas: ' + ($Folders -join ' / ')) }
}

function Get-Data($m) {
    $d = @{}
    foreach ($x in @($m.data)) { if ($null -ne $x -and $null -ne $x.id) { $d[($x.id -split '\.')[-1]] = [string]$x.value } }
    return $d
}
function Get-TargetPorts([string]$which) {
    switch ($INSTSEL[(Fold $which)]) {
        'i1'    { return , @($Ports[0]) }
        'i2'    { return , @($Ports[1]) }
        'both'  { return , @($Ports[0], $Ports[1]) }
        default { return , @($Ports[$Target]) }
    }
}
# número de una acción («Go to number», «Play route number»...): entero de 1 en adelante, o $null
function Get-Num([string]$t) {
    $x = 0.0; $ok = [double]::TryParse(([string]$t).Trim().Replace(',', '.'), [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$x)
    $n = [int][math]::Floor($x); if (-not $ok -or $n -lt 1) { return $null }
    return $n
}
function Set-Target([int]$t, [string]$why = '') {
    $script:Target = $t
    $script:dirty = $true
    Log ('instancia de destino: ' + ($t + 1) + ' (puerto ' + $Ports[$t] + ')' + $(if ($why -ne '') { ' - ' + $why } else { '' }))
}
# Lee la ventana activa que publica el vigilante y, si es una instancia de DCS conocida, la hace destino
function Read-Focus {
    $txt = ''
    try { $txt = [IO.File]::ReadAllText($FocusPath) } catch { return }
    if ($txt -ceq $script:focusSeen) { return }
    $script:focusSeen = $txt
    $script:dirty = $true
    if ($txt -notmatch 'dcs=1') { $script:FocusInst = -1; return }
    $k = -1
    if ($txt -match 'ports=([\d,]*)') {
        $pl = @($Matches[1] -split ',' | Where-Object { $_ -ne '' } | ForEach-Object { [int]$_ })
        for ($j = 0; $j -lt 2; $j++) { if ($pl -contains [int]$Ports[$j]) { $k = $j } }
    }
    if ($k -lt 0 -and $txt -match 'inst=(\S+)') {
        $nm = (Fold $Matches[1]) -replace '\s', '_'
        for ($j = 0; $j -lt 2; $j++) {
            $a = (Fold $Learned[$j]) -replace '\s', '_'; $f = (Fold $Folders[$j]) -replace '\s', '_'
            if (($a -ne '' -and $a -eq $nm) -or ($a -eq '' -and $f -ne '' -and $f -eq $nm)) { $k = $j }
        }
    }
    if ($k -lt 0) { Log ('ventana activa: una instancia de DCS que no reconozco (' + $txt.Trim() + '); revisa los puertos / carpetas de los ajustes'); $script:FocusInst = -1; return }
    $script:FocusInst = $k
    if ($FollowFocus -and $k -ne $Target) { Set-Target $k 'ventana de DCS activa (clic con el raton o cambio de ventana)' }
}

# Vigilante de cambio de ventana (switch_instance.ps1): trae al frente la ventana de DCS que se le pide y publica cual esta activa.
# Va tambien dentro del plugin: con dos instancias, si no esta en marcha (su archivo "vivo" tiene mas de 5 s) el plugin lo arranca
# oculto y el vigilante termina cuando termina el plugin (-Parent). Si ya lo arranco el usuario (Camera6DOF-SwitchHelper.cmd), se
# usa ese: nunca hay dos (el segundo termina solo).
function Switcher-Alive {
    try { return (((Get-Date) - (Get-Item -LiteralPath $SwitchAlive -ErrorAction Stop).LastWriteTime).TotalSeconds -le 5) } catch { return $false }
}
function Ensure-Switcher {
    $on = Switcher-Alive
    if ($on -ne $SwitcherOn) { $script:SwitcherOn = $on; $script:dirty = $true; Log ('vigilante de cambio de ventana: ' + $(if ($on) { 'en marcha' } else { 'NO esta en marcha' })) }
    if ($on -or -not $AutoSwitcher -or -not $TwoInst) { return }
    $now = Get-Date
    if (($now - $switcherLaunch).TotalSeconds -lt 20) { return }
    $script:switcherLaunch = $now
    # el vigilante puede estar en marcha pero ocupado (su archivo "vivo" se ha quedado atras): si su mutex existe, no se lanza otro
    $m = $null
    try {
        if ([System.Threading.Mutex]::TryOpenExisting(('Local\C6D_' + ($SwitchTrigger -replace '[^A-Za-z0-9]', '_')), [ref]$m)) {
            $m.Dispose(); Log 'vigilante de cambio de ventana: en marcha pero no ha dado senales en 5 s (ocupado?): no se lanza otro'; return
        }
    } catch {}
    $ps1 = Join-Path $PSScriptRoot 'switch_instance.ps1'
    if (-not (Test-Path -LiteralPath $ps1)) { Log ('vigilante de cambio de ventana: falta ' + $ps1); return }
    try {
        $a = @('-NoProfile', '-NonInteractive', '-WindowStyle', 'Hidden', '-ExecutionPolicy', 'Bypass', '-File', ('"' + $ps1 + '"'),
               '-Trigger', ('"' + $SwitchTrigger + '"'), '-Alive', ('"' + $SwitchAlive + '"'), '-Log', ('"' + (Join-Path $env:TEMP 'Camera6DOF_SwitchHelper.log') + '"'), '-Parent', [string]$PID)
        # sin ventana ninguna (ni minimizada en la barra de tareas): una ventana nueva, aunque se oculte, puede quitarle el foco a DCS
        $si = New-Object System.Diagnostics.ProcessStartInfo
        $si.FileName = 'powershell.exe'; $si.Arguments = ($a -join ' ')
        $si.UseShellExecute = $false; $si.CreateNoWindow = $true; $si.WindowStyle = [System.Diagnostics.ProcessWindowStyle]::Hidden
        [void][System.Diagnostics.Process]::Start($si)
        Log 'vigilante de cambio de ventana: no estaba en marcha, lanzado por el plugin'
    } catch { Log ('vigilante de cambio de ventana: no se pudo lanzar (' + $_.Exception.Message + '); ejecuta Scripts\Camera6DOF\Camera6DOF-SwitchHelper.cmd') }
}

# Pasa el foco de ventana a la instancia k: escribe la senal del vigilante (Camera6DOF-SwitchHelper.cmd) con su carpeta
function Focus-Instance([int]$k) {
    # v34: si esa instancia ya es la ventana activa no se manda nada (reactivarla le quitaba un instante el mando a DCS)
    if ($FocusInst -eq $k -and (Switcher-Alive)) { Log ('instancia ' + ($k + 1) + ': ya es la ventana activa, no se cambia de ventana'); return }
    $name = $(if ($Learned[$k] -ne '') { $Learned[$k] } else { $Folders[$k] })
    if ($name -eq '') { Log ('aviso: no se sabe la carpeta de Saved Games de la instancia ' + ($k + 1) + '; se busca solo por su puerto') }
    if (-not (Switcher-Alive)) { Log 'AVISO: el vigilante de cambio de ventana no esta en marcha: la ventana no cambiara (el plugin lo arranca solo con dos instancias; si no, ejecuta Scripts\Camera6DOF\Camera6DOF-SwitchHelper.cmd)' }
    $script:switchCount++
    try {
        # port = puerto de ordenes de esa instancia: el vigilante busca el proceso que lo tiene abierto (lo mas fiable);
        # target = su carpeta de Saved Games, por si el puerto no esta abierto (DCS en el menu)
        [IO.File]::WriteAllText($SwitchTrigger, ('{0} {1} port={2} target={3}' -f [DateTimeOffset]::UtcNow.ToUnixTimeSeconds(), $switchCount, $Ports[$k], $name), (New-Object System.Text.UTF8Encoding($false)))
        Log ('foco -> instancia ' + ($k + 1) + ' (puerto ' + $Ports[$k] + ', ' + $name + ')')
    } catch { Log ('no se pudo escribir la senal ' + $SwitchTrigger + ': ' + $_.Exception.Message) }
}

function On-Action($m, [string]$kind) {
    $d = Get-Data $m
    $act = ($m.actionId -split '\.')[-1]
    switch ($act) {
        'camera' {
            $cmd = $CAM[(Fold $d['func'])]; if ($null -eq $cmd) { Log ('función desconocida: ' + $d['func']); return }
            if ($kind -eq 'down') { $op = 'on' } elseif ($kind -eq 'up') { $op = 'off' }   # mantener = activo solo mientras se pulsa
            else { $op = $CAMOP[(Fold $d['op'])]; if ($null -eq $op) { $op = 'toggle' } }
            foreach ($p in (Get-TargetPorts $d['inst'])) { Send-Mod $p $cmd $op }
        }
        'speed' {
            $cmd = $SPEED[(Fold $d['func'])]; if ($null -eq $cmd) { Log ('velocidad desconocida: ' + $d['func']); return }
            foreach ($p in (Get-TargetPorts $d['inst'])) {
                $key = $cmd + '|' + $p
                if ($cmd -eq 'speed_reset' -or $kind -eq 'tap') { if ($kind -ne 'up') { Send-Mod $p $cmd 'tap' } }
                elseif ($kind -eq 'down') { Send-Mod $p $cmd 'down'; $holds[$key] = @{ cmd = $cmd; port = $p; next = (Get-Date).AddMilliseconds(500) } }
                elseif ($kind -eq 'up') { if ($holds.ContainsKey($key)) { $holds.Remove($key) }; Send-Mod $p $cmd 'up' }
            }
        }
        'view' {
            if ($kind -eq 'up') { return }
            $cmd = $VIEW[(Fold $d['func'])]; if ($null -eq $cmd) { Log ('vista desconocida: ' + $d['func']); return }
            foreach ($p in (Get-TargetPorts $d['inst'])) { Send-Mod $p $cmd 'tap' }
        }
        'select' {
            # v0.12.0: elegir (no mueve la camara) y tomar (lleva la camara a lo elegido)
            if ($kind -eq 'up') { return }
            $cmd = $SEL[(Fold $d['func'])]; if ($null -eq $cmd) { Log ('elegir / tomar desconocido: ' + $d['func']); return }
            foreach ($p in (Get-TargetPorts $d['inst'])) { Send-Mod $p $cmd 'tap' }
        }
        'route' {
            # v0.18.0: recorridos de camara (keyframes propios, aparte de los marcadores)
            if ($kind -eq 'up') { return }
            $cmd = $RT[(Fold $d['func'])]; if ($null -eq $cmd) { Log ('recorrido: orden desconocida: ' + $d['func']); return }
            $op = 'tap'
            if ($cmd -eq 'rt_goto' -or $cmd -eq 'rt_kf_goto') { $n = Get-Num $d['num']; if ($null -eq $n) { Log ('recorrido: numero no valido: ' + $d['num']); return }; $op = [string]$n }
            foreach ($p in (Get-TargetPorts $d['inst'])) { Send-Mod $p $cmd $op }
        }
        'dof' {
            # v26: profundidad de campo (DCS-Depth-of-Field): foco, diafragma y lente (elegir y tomar)
            if ($kind -eq 'up') { return }
            $cmd = $DOF[(Fold $d['func'])]; if ($null -eq $cmd) { Log ('profundidad de campo: orden desconocida: ' + $d['func']); return }
            foreach ($p in (Get-TargetPorts $d['inst'])) { Send-Mod $p $cmd 'tap' }
        }
        'dofset' {
            # v26: un ajuste de DCS-Depth-of-Field ('dof_set <0|1> <clave> <valor>'; 1 = con transición)
            if ($kind -eq 'up') { return }
            $key = $DOFKEY[(Fold $d['key'])]; if ($null -eq $key) { Log ('profundidad de campo: ajuste desconocido: ' + $d['key']); return }
            $val = ([string]$d['val']).Trim()
            if ($key -ne 'profile') { $val = $val.Replace(',', '.') }
            if ($val -eq '' -or $val -notmatch '^[A-Za-z0-9 ._+\-#()]+$') { Log ('profundidad de campo: valor no válido para ' + $key + ': ' + $val); return }
            $tr = $(if ($DOFMODE[(Fold $d['mode'])] -eq '1') { '1' } else { '0' })
            foreach ($p in (Get-TargetPorts $d['inst'])) { Send-Mod $p 'dof_set' ($tr + ' ' + $key + ' ' + $val) }
        }
        'bookmark' {
            if ($kind -eq 'up') { return }
            $cmd = $BM[(Fold $d['func'])]; if ($null -eq $cmd) { Log ('marcador desconocido: ' + $d['func']); return }
            $op = 'tap'
            if ($cmd -eq 'bm_goto') { $n = Get-Num $d['num']; if ($null -eq $n) { Log ('ir a marcador: numero no valido: ' + $d['num']); return }; $op = [string]$n }
            foreach ($p in (Get-TargetPorts $d['inst'])) { Send-Mod $p $cmd $op }
        }
        'bmgoto' {
            if ($kind -eq 'up') { return }
            # ir directamente al marcador N de la camara libre: el numero va en el lugar de la operacion ('bm_goto 3')
            $x = 0.0; $ok = [double]::TryParse(([string]$d['num']).Trim().Replace(',', '.'), [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$x)
            $n = [int][math]::Floor($x); if (-not $ok -or $n -lt 1) { Log ('ir a marcador: numero no valido: ' + $d['num']); return }
            foreach ($p in (Get-TargetPorts $d['inst'])) { Send-Mod $p 'bm_goto' ([string]$n) }
        }
        'routego' {
            # v41: elegir el recorrido N y llevar la camara a su keyframe K ('rt_route_goto N K'; despues se reproduce con Play)
            if ($kind -eq 'up') { return }
            $n = Get-Num $d['num']; $k = Get-Num $d['kf']
            if ($null -eq $n) { Log ('ir al recorrido N: numero no valido: ' + $d['num']); return }
            if ($null -eq $k) { $k = 1 }
            foreach ($p in (Get-TargetPorts $d['inst'])) { Send-Mod $p 'rt_route_goto' ([string]$n + ' ' + [string]$k) }
        }
        'rtgoto' {
            if ($kind -eq 'up') { return }
            # v0.19.0: reproducir el recorrido N: el numero va en el lugar de la operacion ('rt_goto 3')
            $x = 0.0; $ok = [double]::TryParse(([string]$d['num']).Trim().Replace(',', '.'), [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$x)
            $n = [int][math]::Floor($x); if (-not $ok -or $n -lt 1) { Log ('reproducir el recorrido N: numero no valido: ' + $d['num']); return }
            foreach ($p in (Get-TargetPorts $d['inst'])) { Send-Mod $p 'rt_goto' ([string]$n) }
        }
        'rtkfgoto' {
            if ($kind -eq 'up') { return }
            # v0.19.0: ir al keyframe N: el numero va en el lugar de la operacion ('rt_kf_goto 3')
            $x = 0.0; $ok = [double]::TryParse(([string]$d['num']).Trim().Replace(',', '.'), [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$x)
            $n = [int][math]::Floor($x); if (-not $ok -or $n -lt 1) { Log ('ir al keyframe N: numero no valido: ' + $d['num']); return }
            foreach ($p in (Get-TargetPorts $d['inst'])) { Send-Mod $p 'rt_kf_goto' ([string]$n) }
        }
        'target' {
            if ($kind -eq 'up') { return }
            switch ($INSTSEL[(Fold $d['choice'])]) { 'i1' { Set-Target 0 } 'i2' { Set-Target 1 } default { Set-Target (1 - $Target) } }
        }
        'focusto' {
            if ($kind -eq 'up') { return }
            switch ($SWITCH[(Fold $d['inst'])]) {
                'focus2'        { Focus-Instance 1; Set-Target 1 }
                'focus_other'   { $k = 1 - $Target; Focus-Instance $k; Set-Target $k }
                'target1'       { Set-Target 0 }
                'target2'       { Set-Target 1 }
                'target_toggle' { Set-Target (1 - $Target) }
                default         { Focus-Instance 0; Set-Target 0 }
            }
        }
        'focus' {
            if ($kind -eq 'up') { return }
            # el vigilante de cambio de instancia es común: basta con que la orden llegue a una instancia
            Send-Mod $Ports[$Target] 'instance_switch' 'tap'
            if (@('si', 'yes') -contains (Fold $d['retarget'])) { Set-Target (1 - $Target) }
        }
        default { Log ('acción desconocida: ' + $m.actionId) }
    }
}

function On-Message($m) {
    $stat.tpIn++
    if ([string]$m.type -ne 'broadcast') {
        $dd = @(); foreach ($x in @($m.data)) { if ($null -ne $x) { $dd += (([string]$x.id -split '\.')[-1] + '=' + [string]$x.value) } }
        Log ('<- Touch Portal: ' + [string]$m.type + ' ' + [string]$m.actionId + ' ' + ($dd -join ', '))
    }
    switch ([string]$m.type) {
        'info'        { Log ('emparejado con Touch Portal ' + $m.tpVersionString); Apply-Settings $m.settings }
        'settings'    { Apply-Settings $m.values }
        'action'      { On-Action $m 'tap' }
        'down'        { On-Action $m 'down' }
        'up'          { On-Action $m 'up' }
        'closePlugin' { Log 'Touch Portal pide cerrar el plugin'; $script:quit = $true }
        'broadcast'   {
            # al cambiar de página Touch Portal no vuelve a aplicar los colores de los botones: se reenvian (cambiando
            # mayusculas / minusculas, para que el valor cambie y salte el evento «cuando el estado cambia»)
            if ([string]$m.event -eq 'pageChange') {
                # los estados On/Off, de estado y de vista: se mandan vacios y otra vez con su valor, para que los eventos
                # «cuando ... pasa a ...» de los botones de la pagina nueva vuelvan a saltar
                foreach ($k in $CHOICEKEYS) { Tp-Send @{ type = 'stateUpdate'; id = ($PluginId + '.ev_' + $k); value = '' } }
                foreach ($k in 'vinfo', 'tgtinfo', 'dofinfo', 'rtinfo') { Tp-Send @{ type = 'stateUpdate'; id = ($PluginId + '.ev_' + $k); value = '' } }
                $tick.Clear()                         # los textos de la pagina nueva se refrescan en el siguiente ciclo
                foreach ($id in @($cache.Keys)) {
                    if ($id -match '\.(status|view|track|sticky|take_track|level|boost_move|boost_turn|autozoom|group_fit|shake|orbit|view_free|view_object|view_external|view_orbit_free|rt_play|rt_loop)$' -or $id -eq 'target') {
                        Tp-Send @{ type = 'stateUpdate'; id = ($PluginId + '.' + $id); value = '' }
                        $cache.Remove($id)
                    }
                }
                $script:nextStates = [DateTime]::MinValue; $script:dirty = $true
            }
        }
        default       { }
    }
}

# Estados: Desconectado (nunca ha dado señales), Sin misión (DCS en el menú), Sin respuesta (estaba en misión y calla
# hace más de 3 s: DCS cargando, colgado o cerrado), En misión
function Get-Group([int]$i) {
    $s = $inst[$i]
    $g = @{}
    if ($null -eq $s) { $status = 'none' }
    elseif ($s.kv['mission'] -ne '1') { $status = 'menu' }
    elseif (((Get-Date) - $s.t).TotalSeconds -gt 3) { $status = 'quiet' }
    else { $status = 'live' }
    $g['status'] = $T_STATUS[$status]
    $live = ($status -eq 'live')
    $g['name'] = $(if ($null -ne $s -and $s.kv['inst']) { $s.kv['inst'] } else { '—' })
    $vn = $(if ($live) { $VIEWNAME[$s.kv['view']] } else { $null })
    $g['view'] = $(if ($null -ne $vn) { $vn } else { '—' })
    foreach ($k in $TOGGLES) { $g[$k] = $(if ($live -and $s.kv[$k] -eq '1') { 'On' } else { 'Off' }) }
    foreach ($v in 'free', 'object', 'external', 'orbit_free') { $g['view_' + $v] = $(if ($live -and $s.kv['view'] -eq $v) { 'On' } else { 'Off' }) }
    $g['speed_move'] = $(if ($live) { $s.kv['speed_move'] } else { '—' })
    $g['speed_turn'] = $(if ($live) { $s.kv['speed_turn'] } else { '—' })
    # marcador y grupo: "2/5" y su nombre; vacio si no hay ninguno (o fuera de mision)
    foreach ($k in 'bm', 'grp') {
        $pos = ''; $name = ''
        if ($live -and $s.kv[$k] -match '^(\d+)/(\d+)$') {
            if ([int]$Matches[1] -gt 0) { $pos = $s.kv[$k]; $name = [string]$s.kv[$k + '_name'] }
            elseif ([int]$Matches[2] -gt 0) { $pos = '-/' + $Matches[2] }
        }
        $g[$k + '_pos'] = $pos; $g[$k + '_name'] = $name
    }
    $g['msg'] = $(if ($live) { [string]$s.kv['msg'] } else { '' })
    # objetivo del seguimiento: grupo, tipo, aviones, distancia, altitud y velocidad (texto ya formateado; vacio sin seguimiento)
    $inv = [Globalization.CultureInfo]::InvariantCulture
    $num = { param($k) $x = 0.0; if ($live -and [double]::TryParse([string]$s.kv[$k], [Globalization.NumberStyles]::Float, $inv, [ref]$x) -and $x -ge 0) { return $x } else { return $null } }
    $hasT = $live -and ([string]$s.kv['tgt'] -ne '')
    $g['tgt_name'] = $(if ($hasT) { [string]$s.kv['tgt'] } else { '' })
    $g['tgt_type'] = $(if ($hasT) { [string]$s.kv['tgt_type'] } else { '' })
    $g['tgt_n'] = $(if ($hasT) { [string]$s.kv['tgt_n'] } else { '' })
    $d = & $num 'tgt_dist'
    $g['tgt_dist'] = $(if ($hasT -and $null -ne $d) { if ($d -ge 1000) { ($d / 1000).ToString('0.00', $inv) + ' km' } else { $d.ToString('0', $inv) + ' m' } } else { '' })
    $a = & $num 'tgt_alt'
    $g['tgt_alt'] = $(if ($hasT -and $null -ne $a) { $a.ToString('0', $inv) + ' m · ' + ($a * 3.28084).ToString('0', $inv) + ' ft' } else { '' })
    $h = & $num 'tgt_agl'
    $g['tgt_agl'] = $(if ($hasT -and $null -ne $h) { $h.ToString('0', $inv) + ' m · ' + ($h * 3.28084).ToString('0', $inv) + ' ft' } else { '' })
    $v = & $num 'tgt_spd'
    $g['tgt_spd'] = $(if ($hasT -and $null -ne $v) { ($v * 3.6).ToString('0', $inv) + ' km/h · ' + ($v * 1.943844).ToString('0', $inv) + ' kt' } else { '' })
    # aeronave / grupo en vista y a cual irian "avion siguiente / anterior" (nombres del editor de misiones; vacio en cabina)
    $hasV = $live -and ([string]$s.kv['vmode'] -eq 'free' -or [string]$s.kv['vmode'] -eq 'ext')
    $g['veh_group'] = $(if ($hasV) { [string]$s.kv['veh'] } else { '' })
    $g['veh_unit'] = $(if ($hasV) { [string]$s.kv['veh_unit'] } else { '' })
    $g['veh_type'] = $(if ($hasV) { [string]$s.kv['veh_type'] } else { '' })
    $g['veh_n'] = $(if ($hasV -and [string]$s.kv['veh_n'] -ne '0') { [string]$s.kv['veh_n'] } else { '' })
    $g['next_name'] = $(if ($hasV) { [string]$s.kv['nxt'] } else { '' })
    $g['next_n'] = $(if ($hasV -and [string]$s.kv['nxt'] -ne '') { [string]$s.kv['nxt_n'] } else { '' })
    $g['prev_name'] = $(if ($hasV) { [string]$s.kv['prv'] } else { '' })
    $g['prev_n'] = $(if ($hasV -and [string]$s.kv['prv'] -ne '') { [string]$s.kv['prv_n'] } else { '' })
    # marcadores (F11 y vista de objeto): a cual irian "marcador siguiente / anterior" ("2/5" y su nombre; vacio si no hay)
    $bn = 0; if ($hasV) { [void][int]::TryParse([string]$s.kv['bmv_n'], [ref]$bn) }   # sin datos de esa instancia ($s vacio) no se lee
    $hasB = $hasV -and $bn -gt 0
    $g['bm_next_name'] = $(if ($hasB) { [string]$s.kv['bmv_next'] } else { '' })
    $g['bm_next_pos'] = $(if ($hasB) { [string]$s.kv['bmv_ni'] + '/' + $bn } else { '' })
    $g['bm_prev_name'] = $(if ($hasB) { [string]$s.kv['bmv_prev'] } else { '' })
    $g['bm_prev_pos'] = $(if ($hasB) { [string]$s.kv['bmv_pi'] + '/' + $bn } else { '' })
    # v0.12.0: lo que esta en camara y lo elegido (avion, vista onboard de su tipo, marcador de F11), con su posicion [i/n]
    $g['cam_name'] = $(if ($live) { [string]$s.kv['cam'] } else { '' })
    foreach ($p in @(@('ac', 'sel_ac'), @('view', 'sel_vw'), @('bm', 'sel_bm'))) {
        $n = 0; if ($live) { [void][int]::TryParse([string]$s.kv[$p[1] + '_n'], [ref]$n) }
        $g['sel_' + $p[0] + '_name'] = $(if ($live) { [string]$s.kv[$p[1]] } else { '' })
        $g['sel_' + $p[0] + '_pos'] = $(if ($n -gt 0) { '[' + [string]$s.kv[$p[1] + '_i'] + '/' + $n + ']' } else { '' })
        # v0.12.1: el anterior y el siguiente de la lista (lo que elegirian las flechas)
        foreach ($w in @(@('prev', '_pi'), @('next', '_ni'))) {
            $g['sel_' + $p[0] + '_' + $w[0] + '_name'] = $(if ($n -gt 0) { [string]$s.kv[$p[1] + '_' + $w[0]] } else { '' })
            $g['sel_' + $p[0] + '_' + $w[0] + '_pos'] = $(if ($n -gt 0) { '[' + [string]$s.kv[$p[1] + $w[1]] + '/' + $n + ']' } else { '' })
        }
    }
    # v0.18.0: recorrido elegido, su posicion [i/n], keyframes, duracion y keyframe por el que va (2/5)
    $rn = 0; if ($live) { [void][int]::TryParse([string]$s.kv['rt_n'], [ref]$rn) }
    $hasR = $rn -gt 0
    $g['rt_name'] = $(if ($hasR) { [string]$s.kv['rt'] } else { '' })
    $g['rt_pos'] = $(if ($hasR) { '[' + [string]$s.kv['rt_i'] + '/' + $rn + ']' } else { '' })
    $g['rt_keys'] = $(if ($hasR) { [string]$s.kv['rt_keys'] } else { '' })
    $g['rt_len'] = $(if ($hasR) { [string]$s.kv['rt_len'] + ' s' } else { '' })
    $g['rt_cur'] = $(if ($hasR -and [string]$s.kv['rt_cur'] -ne '' -and [string]$s.kv['rt_cur'] -ne '0') { [string]$s.kv['rt_cur'] + '/' + [string]$s.kv['rt_keys'] } else { '' })
    # v39: lo que elegirian las flechas: recorrido anterior / siguiente (del mod) y keyframe anterior / siguiente
    $g['rt_prev_name'] = $(if ($hasR) { [string]$s.kv['rt_prev'] } else { '' })
    $g['rt_next_name'] = $(if ($hasR) { [string]$s.kv['rt_next'] } else { '' })
    $rk = 0; $rc = 0
    if ($hasR) { [void][int]::TryParse([string]$s.kv['rt_keys'], [ref]$rk); [void][int]::TryParse([string]$s.kv['rt_cur'], [ref]$rc) }
    $g['rt_kf_next'] = $(if ($rk -gt 0) { [string]$(if ($rc -gt 0) { $rc % $rk + 1 } else { 1 }) + '/' + $rk } else { '' })
    $g['rt_kf_prev'] = $(if ($rk -gt 0) { [string]$(if ($rc -gt 0) { ($rc + $rk - 2) % $rk + 1 } else { $rk }) + '/' + $rk } else { '' })
    # v40: velocidad del tramo que llega al keyframe elegido (m/s)
    $g['rt_spd'] = $(if ($hasR -and [string]$s.kv['rt_spd'] -ne '') { [string]$s.kv['rt_spd'] + ' m/s' } else { '' })
    $g['rt_kf'] = $(if ($hasR -and $g['rt_play'] -eq 'On') { $(if ([string]$s.kv['rt_kf'] -eq '0') { 'travel' } else { [string]$s.kv['rt_kf'] + '/' + [string]$s.kv['rt_keys'] }) } else { '' })
    # v0.22.0: modo cabina (Apagado / Dentro / Fuera) y su color (verde dentro, ambar fuera)
    $cp = $(if ($live) { [string]$s.kv['cockpit'] } else { '0' })
    $g['cockpit'] = $T_COCKPIT[$(if ($cp -eq '1' -or $cp -eq '2') { $cp } else { '0' })]
    # v25: profundidad de campo (DCS-Depth-of-Field): Sin instalar / Apagado / Encendido, perfil, numero f, enfoque y su origen
    $df = $(if ($live) { [string]$s.kv['dof'] } else { '-1' })
    $hasD = $live -and ($df -eq '0' -or $df -eq '1')
    $g['dof'] = $T_DOF[$(if ($df -eq '1' -or $df -eq '0') { $df } else { '-1' })]
    $g['dof_profile'] = $(if ($hasD) { [string]$s.kv['dof_prof'] } else { '' })
    $g['dof_f'] = $(if ($hasD) { 'f/' + [string]$s.kv['dof_f'] } else { '' })
    $fd = & $num 'dof_focus'
    $g['dof_focus'] = $(if ($hasD -and $null -ne $fd -and $fd -gt 0) { if ($fd -ge 1000) { ($fd / 1000).ToString('0.00', $inv) + ' km' } else { $fd.ToString('0', $inv) + ' m' } } else { '' })
    $g['dof_src'] = $(if ($hasD) { $(switch ([string]$s.kv['dof_src']) { 'externo' { 'Camera6DOF' } default { [string]$s.kv['dof_src'] } }) } else { '' })
    # v26: foco elegido / tomado, diafragma y lente elegidos, transición
    $g['dof_sel'] = $(if ($hasD) { [string]$s.kv['dof_sel'] -replace '^Automatico$', 'Automático' } else { '' })
    $sd = & $num 'dof_sel_dist'
    $g['dof_sel_dist'] = $(if ($hasD -and $null -ne $sd -and $sd -gt 0) { if ($sd -ge 1000) { ($sd / 1000).ToString('0.00', $inv) + ' km' } else { $sd.ToString('0', $inv) + ' m' } } else { '' })
    $g['dof_tgt'] = $(if ($hasD) { [string]$s.kv['dof_tgt'] } else { '' })
    $ph = $(if ($hasD -and $T_PHASE.ContainsKey([string]$s.kv['dof_phase'])) { [string]$s.kv['dof_phase'] } else { 'auto' })
    $g['dof_phase'] = $T_PHASE[$ph]
    # v27: foco tomado (On) o automatico (Off), para el color del boton de tomar el foco
    $g['dof_focus_on'] = $(if ($ph -ne 'auto') { 'On' } else { 'Off' })
    $g['dof_profile_sel'] = $(if ($hasD) { [string]$s.kv['dof_prof_sel'] } else { '' })
    $g['dof_f_sel'] = $(if ($hasD) { 'f/' + [string]$s.kv['dof_f_sel'] } else { '' })
    # v28: lo que elegirian las flechas (avion del foco, diafragma y lente anterior / siguiente)
    $g['dof_sel_prev'] = $(if ($hasD) { [string]$s.kv['dof_sel_prev'] -replace '^Automatico$', 'Automático' } else { '' })
    $g['dof_sel_next'] = $(if ($hasD) { [string]$s.kv['dof_sel_next'] -replace '^Automatico$', 'Automático' } else { '' })
    $g['dof_f_prev'] = $(if ($hasD) { 'f/' + [string]$s.kv['dof_f_prev'] } else { '' })
    $g['dof_f_next'] = $(if ($hasD) { 'f/' + [string]$s.kv['dof_f_next'] } else { '' })
    $g['dof_profile_prev'] = $(if ($hasD) { [string]$s.kv['dof_prof_prev'] } else { '' })
    $g['dof_profile_next'] = $(if ($hasD) { [string]$s.kv['dof_prof_next'] } else { '' })
    $g['dof_trans'] = $(if ($hasD) { [string]$s.kv['dof_trans'] + ' s' } else { '' })
    # v31: distancia focal equivalente al zoom actual (para el boton de tomar la lente)
    $mm = & $num 'dof_mm'
    $g['dof_focal'] = $(if ($hasD -and $null -ne $mm -and $mm -gt 0) { $mm.ToString('0', $inv) + ' mm' } else { '' })
    return $g
}
# Eventos para refrescar textos de botones: cuando cambian los datos de vista (veh_*, next_*, prev_*) o los del objetivo
# (tgt_*, solo mientras hay objetivo) de un grupo, su estado interno ev_vinfo / ev_tgtinfo alterna entre «<grupo>: A» y
# «<grupo>: B». Un boton con los dos eventos (A y B) y «cambiar texto del boton» se actualiza con cada cambio. Se mandan
# despues de actualizar los datos, para que el texto ya los lleve.
$VKEYS = @('veh_group', 'veh_unit', 'veh_type', 'veh_n', 'next_name', 'next_n', 'prev_name', 'prev_n', 'bm_next_name', 'bm_next_pos', 'bm_prev_name', 'bm_prev_pos',
           'cam_name', 'sel_ac_name', 'sel_ac_pos', 'sel_view_name', 'sel_view_pos', 'sel_bm_name', 'sel_bm_pos',
           'sel_ac_prev_name', 'sel_ac_prev_pos', 'sel_ac_next_name', 'sel_ac_next_pos', 'sel_view_prev_name', 'sel_view_prev_pos',
           'sel_view_next_name', 'sel_view_next_pos', 'sel_bm_prev_name', 'sel_bm_prev_pos', 'sel_bm_next_name', 'sel_bm_next_pos')
# v27: datos de la profundidad de campo (foco elegido y tomado, diafragma y lente elegidos y actuales)
$DKEYS = @('dof_sel', 'dof_sel_dist', 'dof_tgt', 'dof_phase', 'dof_f', 'dof_f_sel', 'dof_profile', 'dof_profile_sel', 'dof_focus',
           'dof_sel_prev', 'dof_sel_next', 'dof_f_prev', 'dof_f_next', 'dof_profile_prev', 'dof_profile_next', 'dof_focal')
$TKEYS = @('tgt_name', 'tgt_type', 'tgt_n', 'tgt_dist', 'tgt_alt', 'tgt_agl', 'tgt_spd')
# v38: datos de los recorridos (el elegido, su posicion, keyframes y duracion, por donde va y el keyframe actual de edicion)
$RKEYS = @('rt_name', 'rt_pos', 'rt_keys', 'rt_len', 'rt_kf', 'rt_cur', 'rt_prev_name', 'rt_next_name', 'rt_kf_prev', 'rt_kf_next', 'rt_spd')
$tick = @{}
function Tick-Info([string]$g, [string]$kind, $data, $keys, [bool]$only) {
    $sig = ($keys | ForEach-Object { [string]$data[$_] }) -join "`t"
    $key = $g + '.' + $kind
    if ($tick.ContainsKey($key) -and $tick[$key].sig -ceq $sig) { return }
    $prev = $(if ($tick.ContainsKey($key)) { $tick[$key].ab } else { '' })
    if ($only -and [string]$data['tgt_name'] -eq '') { $tick[$key] = @{ sig = $sig; ab = $prev }; return }   # objetivo vacio: no se refresca (el boton vuelve a su texto con su evento Off)
    $ab = $(if ($prev -eq 'A') { 'B' } else { 'A' })
    $tick[$key] = @{ sig = $sig; ab = $ab }
    Tp-Send @{ type = 'stateUpdate'; id = ($PluginId + '.ev_' + $kind); value = ($GROUPNAME[$g] + ': ' + $ab) }
}
# Estados de cada instancia (camera6dof.i1.* / i2.*): no van en entry.tp. Se crean aquí, una vez, cuando hay una segunda instancia
# (su carpeta en los ajustes, una que ya respondió alguna vez, o un estado que llega de su puerto). Con una sola instancia,
# Touch Portal enseña solo los del destino actual.
$TwoInst = $false
# Los estados de cada instancia (camera6dof.i1.*, camera6dof.i2.*): los de la 1 se crean siempre (la pagina del paquete los usa
# tambien con una sola instancia de DCS; sin ellos no mostraba ningun dato); los de la 2, cuando hay segunda instancia.
$InstMade = @($false, $false)
function Make-InstStates([int]$i) {
    if ($InstMade[$i]) { return }
    $InstMade[$i] = $true
    foreach ($d in $STATEDEFS) {
        Tp-Send @{ type = 'createState'; id = ($PluginId + '.i' + ($i + 1) + '.' + $d[0]); desc = $d[1]; defaultValue = $d[2]; parentGroup = ('Camera6DOF · Instance ' + ($i + 1)) }
    }
    Log ('instancia ' + ($i + 1) + ': creados sus estados (' + $STATEDEFS.Count + ')')
}
function Ensure-InstStates {
    Make-InstStates 0
    if ($TwoInst) { return }
    if ($Folders[1] -eq '' -and $Learned[1] -eq '' -and $null -eq $inst[1]) { return }
    $script:TwoInst = $true
    Make-InstStates 1
    Log 'dos instancias'
}
function Update-States {
    Ensure-InstStates
    $groups = @((Get-Group 0), (Get-Group 1))
    foreach ($i in 0, 1) { if ($InstMade[$i]) { foreach ($k in $groups[$i].Keys) { Set-Field ('i' + ($i + 1)) $k $groups[$i][$k] } } }
    foreach ($k in $groups[$Target].Keys) { Set-Field 'cur' $k $groups[$Target][$k] }
    [void](Set-State 'target' ('Instance ' + ($Target + 1)))
    [void](Set-State 'switcher' $(if ($SwitcherOn) { 'Running' } else { 'Not running' }))
    [void](Set-State 'focus' $(if ($FocusInst -ge 0) { 'Instance ' + ($FocusInst + 1) } elseif ($FocusInst -eq -1) { 'Other window' } else { '—' }))
    foreach ($i in 0, 1) {
        if ($InstMade[$i]) {
            Tick-Info ('i' + ($i + 1)) 'vinfo' $groups[$i] $VKEYS $false
            Tick-Info ('i' + ($i + 1)) 'tgtinfo' $groups[$i] $TKEYS $true
            Tick-Info ('i' + ($i + 1)) 'dofinfo' $groups[$i] $DKEYS $false
            Tick-Info ('i' + ($i + 1)) 'rtinfo' $groups[$i] $RKEYS $false
        }
    }
    Tick-Info 'cur' 'vinfo' $groups[$Target] $VKEYS $false
    Tick-Info 'cur' 'tgtinfo' $groups[$Target] $TKEYS $true
    Tick-Info 'cur' 'dofinfo' $groups[$Target] $DKEYS $false
    Tick-Info 'cur' 'rtinfo' $groups[$Target] $RKEYS $false
}

# ---------------------------------------------------------------------------- arranque y bucle principal
Log ('plugin v' + $PLUGIN_VERSION + ' iniciado (PowerShell ' + $PSVersionTable.PSVersion + ', ' + $PSCommandPath + ')')
$deadline = (Get-Date).AddSeconds(60)
while ($true) {
    try { $tcp = New-Object System.Net.Sockets.TcpClient; $tcp.Connect($TpHost, $TpPort); break }
    catch { if ((Get-Date) -gt $deadline) { Log ('ERROR: no se pudo conectar con Touch Portal en ' + $TpHost + ':' + $TpPort); exit 1 }; Start-Sleep -Milliseconds 500 }
}
$tcp.NoDelay = $true
$ns = $tcp.GetStream()
Tp-Send @{ type = 'pair'; id = $PluginId }
$udpReopen = $false
Open-Udp
$nextStates = [DateTime]::MinValue
$forceStates = [DateTime]::MinValue
$nextPing = [DateTime]::MinValue
$nextBeat = (Get-Date).AddSeconds(10)
try {
    while (-not $quit) {
      try {
        Read-Tp
        if ($udpReopen) { $udpReopen = $false; Open-Udp }
        Read-Mod
        $now = Get-Date
        foreach ($h in @($holds.Values)) { if ($now -ge $h.next) { Send-Mod $h.port $h.cmd 'down' -Quiet; $h.next = $now.AddMilliseconds(500) } }
        if ($now -ge $nextBeat) {
            $nextBeat = $now.AddSeconds(30)
            Log ('sigue vivo: mensajes de Touch Portal=' + $stat.tpIn + ', ordenes enviadas=' + $stat.sent + ', estados recibidos instancia 1=' + $stat.rx1 +
                 ' instancia 2=' + $stat.rx2 + ' (estado en 127.0.0.1:' + $NotifyPort + '; ordenes a ' + ($Ports -join ' / ') + ')')
            if ($stat.rx1 + $stat.rx2 -eq 0 -and -not $script:hinted) {
                $script:hinted = $true
                Log ('AVISO: ningun DCS ha respondido. El mod solo responde en mision: en Logs\Camera6DOF_Hook.log de cada instancia ' +
                     'debe salir "control remoto: escuchando ordenes en 127.0.0.1:<puerto>" con el puerto de los ajustes del plugin')
            }
        }
        if ($now -ge $nextPing) {
            # pide el estado a las instancias que no están en misión (para enterarse en cuanto entren)
            for ($i = 0; $i -lt 2; $i++) { $s = $inst[$i]; if ($null -eq $s -or $s.kv['mission'] -ne '1' -or ($now - $s.t).TotalSeconds -gt 3) { Send-Mod $Ports[$i] 'ping' 'tap' -Quiet } }
            $nextPing = $now.AddSeconds(2)
        }
        if ($now -ge $nextFocus) { $nextFocus = $now.AddMilliseconds(200); Read-Focus }
        if ($now -ge $nextSwitcher) { $nextSwitcher = $now.AddSeconds(3); Ensure-Switcher }
        if ($now -ge $nextStates -and ($dirty -or $now -ge $forceStates)) { $dirty = $false; Update-States; $nextStates = $now.AddMilliseconds(100); $forceStates = $now.AddMilliseconds(500) }
      } catch {
        if ($_.Exception.Message -like '*cerrado la conex*') { throw }
        if ($stat.errs++ -lt 50) { Log ('ERROR en el bucle: ' + $_.Exception.Message + ' | ' + $_.InvocationInfo.PositionMessage.Replace("`n", ' ')) }
        Start-Sleep -Milliseconds 200
      }
        Start-Sleep -Milliseconds 10
    }
} catch {
    Log ('fin: ' + $_.Exception.Message)
} finally {
    foreach ($h in @($holds.Values)) { Send-Mod $h.port $h.cmd 'up' }
    try { $udp.Close() } catch {}
    try { $tcp.Close() } catch {}
    Log 'plugin detenido'
}
