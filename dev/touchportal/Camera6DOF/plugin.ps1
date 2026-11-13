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

# Opciones de las acciones (entry.tp) -> órdenes del mod
$CAM   = @{ 'seguimiento' = 'track'; 'seguimiento fijo' = 'sticky'; 'nivelado' = 'level'; 'zoom automatico' = 'autozoom'; 'encuadre de grupo' = 'group_fit'; 'camara en mano' = 'shake'
            'boost de traslacion' = 'boost_move'; 'boost de giro' = 'boost_turn'; 'grabador' = 'record'; 'vista de avion' = 'chase'; 'orbita de grupo' = 'chase_orbit' }
$CAMOP = @{ 'alternar' = 'toggle'; 'encender' = 'on'; 'apagar' = 'off' }
$SPEED = @{ 'traslacion +' = 'move_up'; 'traslacion -' = 'move_down'; 'giro +' = 'turn_up'; 'giro -' = 'turn_down'; 'restablecer' = 'speed_reset' }
$VIEW  = @{ 'f2' = 'view_f2'; 'objeto (ctrl der.+f2)' = 'view_object'; 'camara libre (f11)' = 'view_free'; 'orbita libre' = 'view_orbit_free'
            'avion siguiente' = 'aircraft_next'; 'avion anterior' = 'aircraft_prev'; 'lider del grupo (vista de avion)' = 'chase_leader' }
$SEL   = @{ 'avion siguiente' = 'sel_ac_next'; 'avion anterior' = 'sel_ac_prev'; 'vista onboard siguiente' = 'sel_view_next'; 'vista onboard anterior' = 'sel_view_prev'
            'marcador siguiente' = 'sel_bm_next'; 'marcador anterior' = 'sel_bm_prev'; 'tomar orbita' = 'take_orbit'; 'tomar onboard' = 'take_onboard'; 'tomar libre' = 'take_free'; 'tomar orbita libre' = 'take_orbit_free'; 'tomar cabina' = 'take_cockpit'; 'salir / volver a la cabina' = 'cockpit_swap' }
$BM    = @{ 'guardar' = 'bm_save'; 'siguiente' = 'bm_next'; 'anterior' = 'bm_prev'; 'borrar' = 'bm_delete' }
# v0.18.0: recorridos de camara (keyframes)
$RT    = @{ 'anadir keyframe' = 'rt_add'; 'borrar ultimo keyframe' = 'rt_del'; 'nuevo recorrido' = 'rt_new'; 'recorrido siguiente' = 'rt_next'; 'recorrido anterior' = 'rt_prev'
            'reproducir' = 'rt_play'; 'parar' = 'rt_stop'; 'bucle (encender / apagar)' = 'rt_loop'
            'keyframe siguiente' = 'rt_kf_next'; 'keyframe anterior' = 'rt_kf_prev'; 'sustituir keyframe' = 'rt_kf_set'; 'insertar keyframe despues' = 'rt_kf_ins'; 'borrar keyframe actual' = 'rt_kf_del' }
# v26: profundidad de campo (DCS-Depth-of-Field, mod aparte; Camera6DOF le pasa los botones): foco, diafragma, lente
$DOF = @{ 'encender / apagar' = 'dof_toggle'; 'foco: avion anterior' = 'dof_ac_prev'; 'foco: avion siguiente' = 'dof_ac_next'
          'foco: tomar' = 'dof_focus_take'; 'foco: seguir al objetivo (encender / apagar)' = 'dof_follow'; 'foco: automatico' = 'dof_auto'
          'diafragma: abrir un paso (f menor)' = 'dof_f_open'; 'diafragma: cerrar un paso (f mayor)' = 'dof_f_close'; 'diafragma: tomar' = 'dof_f_take'
          'lente: perfil anterior' = 'dof_profile_prev'; 'lente: perfil siguiente' = 'dof_profile_next'; 'lente: tomar' = 'dof_profile_take'
          'foco: tomar / automatico (alternar)' = 'dof_focus_toggle'; 'modo de enfoque automatico' = 'dof_mode'; 'aviso en pantalla (encender / apagar)' = 'dof_osd' }
# v26: ajustes de DCS-Depth-of-Field (acción «Profundidad de campo: ajuste»): texto del desplegable -> clave de LensDOF.cfg
$DOFKEY = @{ 'perfil de lente (nombre)' = 'profile'; 'numero f (0 = plena apertura)' = 'fnumber'; 'fuerza' = 'strength'
             'radio maximo (%)' = 'max_radius'; 'muestras del bokeh' = 'samples'; 'ancho del sensor (mm)' = 'sensor_mm'
             'mas bokeh en las luces' = 'bokeh_lights'; 'transicion (s)' = 'transition'; 'aviso en pantalla (1 / 0)' = 'osd'
             'efecto encendido (1 / 0)' = 'enabled'; 'enfoque automatico (0 centro, 1 modelo proximo al centro, 2 modelo mas cercano)' = 'focus_mode'; 'zona de busqueda del enfoque' = 'focus_area'
             'enfoque fijo (m; 0 = automatico)' = 'focus_manual'; 'suavizado del enfoque (s)' = 'focus_smooth'; 'autofoco: mantener el avion perdido (s)' = 'focus_hold'
             'autofoco: tiempo para cambiar de avion (s)' = 'focus_switch'; 'enfoque maximo (m)' = 'focus_max'; 'enfoque desde camera6dof (1 / 0)' = 'focus_external'
             'vineteo' = 'vignette'; 'aberracion cromatica lateral' = 'ca_lateral'; 'destellos' = 'flare'
             'umbral de los destellos' = 'flare_threshold'; 'respiracion de foco' = 'breathing'; 'modo de depuracion (0-4)' = 'debug' }
$VIEWNAME = @{ 'free' = 'F11'; 'object' = 'Objeto'; 'external' = 'Externa'; 'orbit_free' = 'Órbita libre'; 'other' = 'Otra'; 'none' = 'Ninguna' }
$TOGGLES = @('track', 'sticky', 'level', 'boost_move', 'boost_turn', 'autozoom', 'group_fit', 'shake', 'orbit', 'rt_play', 'rt_loop', 'dof_follow', 'dof_osd', 'dof_focus_on')
$TEXTKEYS = @('rt', 'bm_name', 'grp_name', 'msg', 'tgt', 'tgt_type', 'veh', 'veh_unit', 'veh_type', 'nxt', 'prv', 'bmv_next', 'bmv_prev', 'cam', 'sel_ac', 'sel_vw', 'sel_bm', 'sel_ac_prev', 'sel_ac_next', 'sel_vw_prev', 'sel_vw_next', 'sel_bm_prev', 'sel_bm_next', 'dof_prof', 'dof_src', 'dof_prof_sel', 'dof_sel', 'dof_tgt', 'dof_sel_prev', 'dof_sel_next', 'dof_prof_prev', 'dof_prof_next')
# colores para «Cambiar aspecto según estado del plug-in»: Touch Portal los quiere como #AARRGGBB
$Colors = @{ on = '#FF2E9E44'; off = '#FF3A3A3A'; warn = '#FFC98A00'; err = '#FFA62E2E' }
$colorLower = $false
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
$FocusInst = -2          # -2 = sin datos, -1 = otra ventana (no DCS), 0 / 1 = instancia
$focusSeen = ''
$nextFocus = [DateTime]::MinValue
$switchCount = 0     # se alterna al cambiar de página para que Touch Portal vuelva a aplicar los colores

$Ports = @(47713, 47714)
$NotifyPort = 47700
$Target = 0
$inst = @{}            # índice de instancia -> @{ t = última noticia; kv = clave=valor del último estado }
$holds = @{}           # 'orden|puerto' -> @{ cmd; port; next } (órdenes mantenidas: se repite 'down' cada 0.5 s)
$cache = @{}           # id de estado -> último valor enviado a Touch Portal
$quit = $false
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
        if ($data -notmatch '^C6S1 (\d+) (.*)$') { if ($stat.errs++ -lt 20) { Log ('estado no valido: ' + $data.Substring(0, [Math]::Min(80, $data.Length))) }; continue }
        $p = [int]$Matches[1]
        $i = -1
        for ($j = 0; $j -lt $Ports.Count; $j++) { if ([int]$Ports[$j] -eq $p) { $i = $j } }
        if ($i -lt 0) { if ($stat.rxOther++ -lt 5) { Log ('estado de un puerto que no esta en los ajustes: ' + $p + ' (puertos: ' + ($Ports -join ' / ') + ')') }; continue }
        if ($i -eq 0) { $stat.rx1++ } else { $stat.rx2++ }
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
$CHOICEKEYS = @('status', 'view', 'track', 'sticky', 'level', 'boost_move', 'boost_turn', 'autozoom', 'group_fit', 'shake', 'orbit', 'view_free', 'view_object', 'view_external', 'view_orbit_free', 'dof_focus_on')
$GROUPNAME = @{ 'i1' = 'Instancia 1'; 'i2' = 'Instancia 2'; 'cur' = 'Destino actual' }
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
            if ($n -like 'carpeta*') {
                $f = ([string]$prop.Value).Trim()
                $k = $(if ($n -like '*instancia 2*') { 1 } else { 0 })
                if ($Folders[$k] -ne $f) { $Folders[$k] = $f; $changed = $true }
                continue
            }
            if ($n -like 'destino*') {
                $ff = -not (@('no', '0', 'false', 'off') -contains (Fold ([string]$prop.Value)))
                if ($FollowFocus -ne $ff) { $script:FollowFocus = $ff; $changed = $true }
                continue
            }
            if ($n -like 'color*') {
                $c = ([string]$prop.Value).Trim().TrimStart('#')
                if ($c -notmatch '^([0-9A-Fa-f]{6}|[0-9A-Fa-f]{8})$') { Log ('ajuste de color no valido (usa #RRGGBB): ' + $prop.Name + ' = ' + $prop.Value); continue }
                if ($c.Length -eq 6) { $c = 'FF' + $c }
                $c = '#' + $c.ToUpperInvariant()
                $slot = $(if ($n -like '*inactivo*') { 'off' } elseif ($n -like '*activo*') { 'on' } elseif ($n -like '*sin respuesta*') { 'warn' } elseif ($n -like '*desconectado*') { 'err' } else { $null })
                if ($null -ne $slot -and $Colors[$slot] -ne $c) { $Colors[$slot] = $c; $changed = $true }
                continue
            }
            if (-not [int]::TryParse([string]$prop.Value, [ref]$v) -or $v -lt 1024 -or $v -gt 65535) { continue }
            if ($n -like '*instancia 1*' -and $Ports[0] -ne $v) { $script:Ports[0] = $v; $changed = $true }
            elseif ($n -like '*instancia 2*' -and $Ports[1] -ne $v) { $script:Ports[1] = $v; $changed = $true }
            elseif ($n -like '*estado*' -and $NotifyPort -ne $v) { $script:NotifyPort = $v; $script:udpReopen = $true; $changed = $true }
        }
    }
    if ($changed) { $script:inst = @{}; $script:focusSeen = ''; Log ('ajustes: órdenes a ' + ($Ports -join ' / ') + ', estado en ' + $NotifyPort + '; destino = ventana activa: ' + $FollowFocus + '; colores activo ' + $Colors.on + ', inactivo ' + $Colors.off + ', sin respuesta ' + $Colors.warn + ', desconectado ' + $Colors.err) }
}

function Get-Data($m) {
    $d = @{}
    foreach ($x in @($m.data)) { if ($null -ne $x -and $null -ne $x.id) { $d[($x.id -split '\.')[-1]] = [string]$x.value } }
    return $d
}
function Get-TargetPorts([string]$which) {
    switch (Fold $which) {
        'instancia 1' { return , @($Ports[0]) }
        'instancia 2' { return , @($Ports[1]) }
        'ambas'       { return , @($Ports[0], $Ports[1]) }
        default       { return , @($Ports[$Target]) }
    }
}
function Set-Target([int]$t, [string]$why = '') {
    $script:Target = $t
    Log ('instancia de destino: ' + ($t + 1) + ' (puerto ' + $Ports[$t] + ')' + $(if ($why -ne '') { ' - ' + $why } else { '' }))
}
# Lee la ventana activa que publica el vigilante y, si es una instancia de DCS conocida, la hace destino
function Read-Focus {
    $txt = ''
    try { $txt = [IO.File]::ReadAllText($FocusPath) } catch { return }
    if ($txt -ceq $script:focusSeen) { return }
    $script:focusSeen = $txt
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

# Pasa el foco de ventana a la instancia k: escribe la senal del vigilante (Camera6DOF-SwitchHelper.cmd) con su carpeta
function Focus-Instance([int]$k) {
    $name = $(if ($Learned[$k] -ne '') { $Learned[$k] } else { $Folders[$k] })
    if ($name -eq '') { Log ('aviso: no se sabe la carpeta de Saved Games de la instancia ' + ($k + 1) + '; se busca solo por su puerto') }
    try {
        $age = ((Get-Date) - (Get-Item -LiteralPath $SwitchAlive -ErrorAction Stop).LastWriteTime).TotalSeconds
        if ($age -gt 5) { Log 'AVISO: el vigilante de cambio de ventana no esta en marcha (ejecuta Scripts\Camera6DOF\Camera6DOF-SwitchHelper.cmd)' }
    } catch { Log 'AVISO: el vigilante de cambio de ventana no esta en marcha (ejecuta Scripts\Camera6DOF\Camera6DOF-SwitchHelper.cmd)' }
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
            foreach ($p in (Get-TargetPorts $d['inst'])) { Send-Mod $p $cmd 'tap' }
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
            $tr = $(if ((Fold $d['mode']) -like 'con*') { '1' } else { '0' })
            foreach ($p in (Get-TargetPorts $d['inst'])) { Send-Mod $p 'dof_set' ($tr + ' ' + $key + ' ' + $val) }
        }
        'bookmark' {
            if ($kind -eq 'up') { return }
            $cmd = $BM[(Fold $d['func'])]; if ($null -eq $cmd) { Log ('marcador desconocido: ' + $d['func']); return }
            foreach ($p in (Get-TargetPorts $d['inst'])) { Send-Mod $p $cmd 'tap' }
        }
        'bmgoto' {
            if ($kind -eq 'up') { return }
            # ir directamente al marcador N de la camara libre: el numero va en el lugar de la operacion ('bm_goto 3')
            $x = 0.0; $ok = [double]::TryParse(([string]$d['num']).Trim().Replace(',', '.'), [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$x)
            $n = [int][math]::Floor($x); if (-not $ok -or $n -lt 1) { Log ('ir a marcador: numero no valido: ' + $d['num']); return }
            foreach ($p in (Get-TargetPorts $d['inst'])) { Send-Mod $p 'bm_goto' ([string]$n) }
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
            switch (Fold $d['choice']) { 'instancia 1' { Set-Target 0 } 'instancia 2' { Set-Target 1 } default { Set-Target (1 - $Target) } }
        }
        'focusto' {
            if ($kind -eq 'up') { return }
            $k = $(if ((Fold $d['inst']) -eq 'instancia 2') { 1 } else { 0 })
            Focus-Instance $k
            Set-Target $k
        }
        'focus' {
            if ($kind -eq 'up') { return }
            # el vigilante de cambio de instancia es común: basta con que la orden llegue a una instancia
            Send-Mod $Ports[$Target] 'instance_switch' 'tap'
            if ((Fold $d['retarget']) -eq 'si') { Set-Target (1 - $Target) }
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
                $script:colorLower = -not $script:colorLower
                # los estados On/Off, de estado y de vista: se mandan vacios y otra vez con su valor, para que los eventos
                # «cuando ... pasa a ...» de los botones de la pagina nueva vuelvan a saltar
                foreach ($k in $CHOICEKEYS) { Tp-Send @{ type = 'stateUpdate'; id = ($PluginId + '.ev_' + $k); value = '' } }
                foreach ($k in 'vinfo', 'tgtinfo', 'dofinfo') { Tp-Send @{ type = 'stateUpdate'; id = ($PluginId + '.ev_' + $k); value = '' } }
                $tick.Clear()                         # los textos de la pagina nueva se refrescan en el siguiente ciclo
                foreach ($id in @($cache.Keys)) {
                    if ($id -match '\.(status|view|track|sticky|level|boost_move|boost_turn|autozoom|group_fit|shake|orbit|view_free|view_object|view_external|view_orbit_free)$' -or $id -eq 'target') {
                        Tp-Send @{ type = 'stateUpdate'; id = ($PluginId + '.' + $id); value = '' }
                        $cache.Remove($id)
                    }
                }
                $script:nextStates = [DateTime]::MinValue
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
    if ($null -eq $s) { $status = 'Desconectado' }
    elseif ($s.kv['mission'] -ne '1') { $status = 'Sin misión' }
    elseif (((Get-Date) - $s.t).TotalSeconds -gt 3) { $status = 'Sin respuesta' }
    else { $status = 'En misión' }
    $g['status'] = $status
    $live = ($status -eq 'En misión')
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
    $g['rt_kf'] = $(if ($hasR -and $g['rt_play'] -eq 'On') { $(if ([string]$s.kv['rt_kf'] -eq '0') { 'viaje' } else { [string]$s.kv['rt_kf'] + '/' + [string]$s.kv['rt_keys'] }) } else { '' })
    # v0.22.0: modo cabina (Apagado / Dentro / Fuera) y su color (verde dentro, ambar fuera)
    $cp = $(if ($live) { [string]$s.kv['cockpit'] } else { '0' })
    $g['cockpit'] = $(switch ($cp) { '1' { 'Dentro' } '2' { 'Fuera' } default { 'Apagado' } })
    $g['cockpit_color'] = $(switch ($cp) { '1' { $Colors.on } '2' { $Colors.warn } default { $Colors.off } })
    # v25: profundidad de campo (DCS-Depth-of-Field): Sin instalar / Apagado / Encendido, perfil, numero f, enfoque y su origen
    $df = $(if ($live) { [string]$s.kv['dof'] } else { '-1' })
    $hasD = $live -and ($df -eq '0' -or $df -eq '1')
    $g['dof'] = $(switch ($df) { '1' { 'Encendido' } '0' { 'Apagado' } default { 'Sin instalar' } })
    $g['dof_color'] = $(switch ($df) { '1' { $Colors.on } '0' { $Colors.off } default { $Colors.warn } })
    $g['dof_profile'] = $(if ($hasD) { [string]$s.kv['dof_prof'] } else { '' })
    $g['dof_f'] = $(if ($hasD) { 'f/' + [string]$s.kv['dof_f'] } else { '' })
    $fd = & $num 'dof_focus'
    $g['dof_focus'] = $(if ($hasD -and $null -ne $fd -and $fd -gt 0) { if ($fd -ge 1000) { ($fd / 1000).ToString('0.00', $inv) + ' km' } else { $fd.ToString('0', $inv) + ' m' } } else { '' })
    $g['dof_src'] = $(if ($hasD) { $(switch ([string]$s.kv['dof_src']) { 'externo' { 'Camera6DOF' } default { [string]$s.kv['dof_src'] } }) } else { '' })
    # v26: foco elegido / tomado, diafragma y lente elegidos, transición
    $g['dof_sel'] = $(if ($hasD) { $(if ([string]$s.kv['dof_sel'] -eq 'Automatico') { 'Automático' } else { [string]$s.kv['dof_sel'] }) } else { '' })
    $sd = & $num 'dof_sel_dist'
    $g['dof_sel_dist'] = $(if ($hasD -and $null -ne $sd -and $sd -gt 0) { if ($sd -ge 1000) { ($sd / 1000).ToString('0.00', $inv) + ' km' } else { $sd.ToString('0', $inv) + ' m' } } else { '' })
    $g['dof_tgt'] = $(if ($hasD) { [string]$s.kv['dof_tgt'] } else { '' })
    $g['dof_phase'] = $(switch ($(if ($hasD) { [string]$s.kv['dof_phase'] } else { '' })) { 'transicion' { 'Transición' } 'fijo' { 'Fijo' } 'siguiendo' { 'Siguiendo' } default { 'Automático' } })
    # v27: foco tomado (On) o automatico (Off), para el color del boton de tomar el foco
    $g['dof_focus_on'] = $(if ($g['dof_phase'] -ne 'Automático') { 'On' } else { 'Off' })
    $g['dof_profile_sel'] = $(if ($hasD) { [string]$s.kv['dof_prof_sel'] } else { '' })
    $g['dof_f_sel'] = $(if ($hasD) { 'f/' + [string]$s.kv['dof_f_sel'] } else { '' })
    # v28: lo que elegirian las flechas (avion del foco, diafragma y lente anterior / siguiente)
    $g['dof_sel_prev'] = $(if ($hasD) { $(if ([string]$s.kv['dof_sel_prev'] -eq 'Automatico') { 'Automático' } else { [string]$s.kv['dof_sel_prev'] }) } else { '' })
    $g['dof_sel_next'] = $(if ($hasD) { $(if ([string]$s.kv['dof_sel_next'] -eq 'Automatico') { 'Automático' } else { [string]$s.kv['dof_sel_next'] }) } else { '' })
    $g['dof_f_prev'] = $(if ($hasD) { 'f/' + [string]$s.kv['dof_f_prev'] } else { '' })
    $g['dof_f_next'] = $(if ($hasD) { 'f/' + [string]$s.kv['dof_f_next'] } else { '' })
    $g['dof_profile_prev'] = $(if ($hasD) { [string]$s.kv['dof_prof_prev'] } else { '' })
    $g['dof_profile_next'] = $(if ($hasD) { [string]$s.kv['dof_prof_next'] } else { '' })
    $g['dof_trans'] = $(if ($hasD) { [string]$s.kv['dof_trans'] + ' s' } else { '' })
    # colores
    $sc = switch ($status) { 'En misión' { $Colors.on } 'Sin misión' { $Colors.off } 'Sin respuesta' { $Colors.warn } default { $Colors.err } }
    $g['status_color'] = $sc
    foreach ($k in $TOGGLES) { $g[$k + '_color'] = $(if ($g[$k] -eq 'On') { $Colors.on } else { $Colors.off }) }
    if ($colorLower) { foreach ($k in @($g.Keys)) { if ($k -like '*_color') { $g[$k] = $g[$k].ToLowerInvariant() } } }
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
           'dof_sel_prev', 'dof_sel_next', 'dof_f_prev', 'dof_f_next', 'dof_profile_prev', 'dof_profile_next')
$TKEYS = @('tgt_name', 'tgt_type', 'tgt_n', 'tgt_dist', 'tgt_alt', 'tgt_agl', 'tgt_spd')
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
function Update-States {
    $groups = @((Get-Group 0), (Get-Group 1))
    foreach ($i in 0, 1) { foreach ($k in $groups[$i].Keys) { Set-Field ('i' + ($i + 1)) $k $groups[$i][$k] } }
    foreach ($k in $groups[$Target].Keys) { Set-Field 'cur' $k $groups[$Target][$k] }
    [void](Set-State 'target' ('Instancia ' + ($Target + 1)))
    [void](Set-State 'focus' $(if ($FocusInst -ge 0) { 'Instancia ' + ($FocusInst + 1) } elseif ($FocusInst -eq -1) { 'Otra ventana' } else { '—' }))
    foreach ($i in 0, 1) {
        Tick-Info ('i' + ($i + 1)) 'vinfo' $groups[$i] $VKEYS $false
        Tick-Info ('i' + ($i + 1)) 'tgtinfo' $groups[$i] $TKEYS $true
        Tick-Info ('i' + ($i + 1)) 'dofinfo' $groups[$i] $DKEYS $false
    }
    Tick-Info 'cur' 'vinfo' $groups[$Target] $VKEYS $false
    Tick-Info 'cur' 'tgtinfo' $groups[$Target] $TKEYS $true
    Tick-Info 'cur' 'dofinfo' $groups[$Target] $DKEYS $false
}

# ---------------------------------------------------------------------------- arranque y bucle principal
Log ('plugin v28 iniciado (PowerShell ' + $PSVersionTable.PSVersion + ', ' + $PSCommandPath + ')')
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
        if ($now -ge $nextStates) { Update-States; $nextStates = $now.AddMilliseconds(100) }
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
