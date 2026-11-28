# Camera6DOF (Deliverator): vigilante que pasa el foco de ventana a la siguiente instancia de DCS.
# Normalmente lo arrancas tu con Camera6DOF-SwitchHelper.cmd (-Persistent: sigue hasta que cierres su ventana). Tambien
# puede lanzarlo el hook (instance.autostart = true); en ese caso se cierra solo cuando ya no hay ningun proceso DCS.
# Espera la senal del hook (un archivo que el hook reescribe al pulsar el boton "instance.switch") o del plugin de
# Touch Portal. Si la senal lleva "target=<carpeta de Saved Games>" (p. ej. target=DCS.instancia1) trae al frente ESA
# instancia (la que se lanzo con -w <carpeta>; sin -w es "DCS") y la deja activa (teclado y raton); sin target pasa a la siguiente.
# Solo mira los procesos "DCS" del usuario, trae una de sus ventanas al frente y, si hace falta, lleva el puntero dentro; no lee ni escribe nada mas
# (salvo la senal, un archivo "vivo", el archivo de ventana activa y las lineas de diagnostico que anade al archivo -Log).
# Ventana activa: cuando cambia la ventana en primer plano (por ejemplo, al hacer clic con el raton en otra instancia de DCS),
# escribe en -Focus (por defecto Camera6DOF_focus.txt junto a la senal) que instancia es: el plugin de Touch Portal la toma como
# destino. Formato: "<ticks> dcs=1 pid=<pid> inst=<carpeta> ports=<puerto de ordenes del mod> seq=<n>" o "<ticks> dcs=0 pid=<pid> seq=<n>"
# (seq cuenta los cambios de ventana: el mod ve asi tambien una perdida del foco muy corta), mas " act=<n>" (cuenta las veces que
# el vigilante ha activado una ventana: el mod suelta los ejes, porque DCS puede perder un cambio del mando mientras). Mira la
# ventana activa cada 50 ms.
# v0.33.2: una ventana que ya esta en primer plano no se toca (antes se volvia a activar entera, y en la v0.33.0 incluso se
# minimizaba y restauraba: DCS perdia un instante el mando y un eje se podia quedar movido).
# Senal con "index=<n>" (botones del mando "pasar a la instancia 1 / 2"): la n-esima instancia, ordenadas por su puerto de ordenes.
# -Parent <pid>: lo lanza el plugin de Touch Portal; termina cuando ese proceso deja de existir.
param([string]$Trigger = '', [string]$Alive = '', [string]$Log = '', [string]$Focus = '', [switch]$Persistent, [int]$Parent = 0)

function Note([string]$m) {
    try { Write-Host ((Get-Date -Format 'HH:mm:ss.fff') + '  ' + $m) } catch {}
    if ($Log -ne '') { try { Add-Content -LiteralPath $Log -Value ((Get-Date -Format 'HH:mm:ss.fff') + '  ps1: ' + $m) -Encoding ASCII } catch {} }
}
# el registro no crece sin fin: si pasa de 1 MB se empieza de cero (v0.45.2)
if ($Log -ne '') { try { if ((Test-Path -LiteralPath $Log) -and (Get-Item -LiteralPath $Log).Length -gt 1MB) { Remove-Item -LiteralPath $Log } } catch {} }
function ReadTrigger { try { return [IO.File]::ReadAllText($Trigger) } catch { return '' } }

if ($Trigger -eq '' -or $Alive -eq '') { Note 'faltan -Trigger / -Alive: nada que hacer'; exit 1 }
if ($Focus -eq '') { try { $Focus = Join-Path (Split-Path -Parent $Trigger) 'Camera6DOF_focus.txt' } catch { $Focus = '' } }
Note ('vigilante iniciado' + $(if ($Persistent) { ' (persistente)' } elseif ($Parent -gt 0) { ' (lanzado por el plugin de Touch Portal, pid ' + $Parent + ')' } else { '' }) + ' (PowerShell ' + $PSVersionTable.PSVersion + ', politica ' + (Get-ExecutionPolicy) + ') senal=' + $Trigger)

# un solo vigilante por archivo de senal
$mutex = New-Object System.Threading.Mutex($false, ('Local\C6D_' + ($Trigger -replace '[^A-Za-z0-9]', '_')))
if (-not $mutex.WaitOne(0)) { Note 'ya hay otro vigilante activo: este termina'; exit 0 }

try {
    Add-Type -ErrorAction Stop @'
using System;
using System.Runtime.InteropServices;
public class C6DWin {
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
    [DllImport("user32.dll")] public static extern bool ShowWindowAsync(IntPtr h, int c);
    [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
    [DllImport("user32.dll")] public static extern bool IsHungAppWindow(IntPtr h);
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a, uint b, bool f);
    [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
    [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
    [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, int flags, IntPtr extra);
    [DllImport("user32.dll")] public static extern IntPtr SetActiveWindow(IntPtr h);
    [DllImport("user32.dll")] public static extern IntPtr SetFocus(IntPtr h);
    [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
    [DllImport("user32.dll")] public static extern void SwitchToThisWindow(IntPtr h, bool altTab);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
    [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
    [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
    [DllImport("user32.dll")] public static extern bool ClipCursor(IntPtr r);
    [DllImport("user32.dll")] public static extern bool GetGUIThreadInfo(uint thread, ref GUITHREADINFO info);
    [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
    [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }
    [StructLayout(LayoutKind.Sequential)] public struct GUITHREADINFO {
        public int cbSize; public int flags; public IntPtr hwndActive; public IntPtr hwndFocus; public IntPtr hwndCapture;
        public IntPtr hwndMenuOwner; public IntPtr hwndMoveSize; public IntPtr hwndCaret; public RECT rcCaret;
    }
}
'@
    Note 'Add-Type correcto'

    $cmdCache = @{}; $cmdKnown = @{}
    function InstanceOf($p) {
        # carpeta de Saved Games de un proceso DCS, sacada de su linea de comandos (-w <carpeta>); sin -w es "DCS"
        if (-not $cmdCache.ContainsKey($p.Id)) {
            $cl = ''
            try { $cl = [string](Get-CimInstance Win32_Process -Filter ('ProcessId=' + $p.Id) -ErrorAction Stop).CommandLine }
            catch { try { $cl = [string](Get-WmiObject Win32_Process -Filter ('ProcessId=' + $p.Id) -ErrorAction Stop).CommandLine } catch {} }
            $name = 'DCS'
            $cmdKnown[$p.Id] = ($cl -ne '')
            if ($cl -eq '') { Note ('AVISO: no se puede leer la linea de comandos del pid ' + $p.Id + ' (DCS como administrador y el vigilante no?)') }
            if ($cl -match '(?i)(?:^|\s)-w\s+"([^"]+)"') { $name = $Matches[1] }
            elseif ($cl -match '(?i)(?:^|\s)-w\s+(\S+)') { $name = $Matches[1] }
            $cmdCache[$p.Id] = $name
            Note ('pid ' + $p.Id + ' = instancia ' + $name + ' (' + $cl + ')')
        }
        return $cmdCache[$p.Id]
    }

    # Lo que cada instancia deja dicho de si misma (hook_instance.lua): Camera6DOF_inst_<carpeta>.txt = "port=<puerto> inst=<carpeta>".
    # Con la carpeta de cada proceso (su linea de comandos) da su puerto de ordenes sin preguntar a Windows por los puertos (lento).
    $regDir = ''
    try { $regDir = Split-Path -Parent $Trigger } catch {}
    function RegPorts {
        $r = @{}
        if ($regDir -eq '') { return $r }
        try {
            foreach ($f in @(Get-ChildItem -LiteralPath $regDir -Filter 'Camera6DOF_inst_*.txt' -ErrorAction Stop)) {
                $t = ''
                try { $t = [IO.File]::ReadAllText($f.FullName) } catch {}
                if ($t -match 'port=(\d+)\s+inst=(\S+)') { $r[$Matches[2].ToLower()] = [int]$Matches[1] }
            }
        } catch {}
        return $r
    }
    # puerto de ordenes del mod de un proceso DCS (0 = no se sabe)
    function ModPortOf($p, $reg) {
        $n = ((InstanceOf $p) -replace '\s', '_').ToLower()
        if (-not $cmdKnown[$p.Id]) { return 0 }
        if ($reg.ContainsKey($n)) { return [int]$reg[$n] }
        return 0
    }

    # Hilo de la ventana h y si ese hilo tiene h como ventana activa y con el foco del teclado
    function ActiveIn($h) {
        $dummy = 0
        $th = [C6DWin]::GetWindowThreadProcessId($h, [ref]$dummy)
        $gi = New-Object C6DWin+GUITHREADINFO
        $gi.cbSize = [Runtime.InteropServices.Marshal]::SizeOf([type][C6DWin+GUITHREADINFO])
        if (-not [C6DWin]::GetGUIThreadInfo($th, [ref]$gi)) { return $false }
        return ($gi.hwndActive -eq $h) -and ($gi.hwndFocus -ne [IntPtr]::Zero)
    }
    # hecho = Windows la tiene en primer plano (es lo que mira DCS para leer el mando); lo de activa y con foco solo se anota
    function Done($h) { return ([C6DWin]::GetForegroundWindow() -eq $h) }

    # Trae la ventana h al frente Y la deja activa con el foco del teclado (no basta con dibujarla encima: DCS solo lee
    # teclado y raton en la ventana activa). Despues lleva el puntero del raton dentro de ella si estaba fuera.
    function BringToFront($h, $fg) {
        if ($h -eq $fg -and -not [C6DWin]::IsIconic($h)) { Note ('ya esta en primer plano: no se toca (activa y con foco=' + (ActiveIn $h) + ')'); return }
        # se va a activar una ventana: los ejes de las dos se sueltan (el mod lo ve en act= del archivo de ventana activa)
        $script:actCount++; $script:focusForce = $true
        if ([C6DWin]::IsIconic($h)) { [void][C6DWin]::ShowWindowAsync($h, 9) }
        $dummy = 0
        $fgThread = [C6DWin]::GetWindowThreadProcessId($fg, [ref]$dummy)
        $tgThread = [C6DWin]::GetWindowThreadProcessId($h, [ref]$dummy)
        $me = [C6DWin]::GetCurrentThreadId()
        # una ventana que no responde (DCS cargando una mision): unir las colas de entrada con ella dejaria al vigilante parado
        # hasta que responda. Con ella no se unen las colas: solo Alt + SetForegroundWindow y el camino de Alt+Tab
        $hung = $false
        try { $hung = [C6DWin]::IsHungAppWindow($h) -or ($fg -ne [IntPtr]::Zero -and [C6DWin]::IsHungAppWindow($fg)) } catch {}
        if ($hung) { Note 'la ventana de destino o la que esta en primer plano no responde (cargando?): cambio sin unir las colas de entrada' }
        # pulsar y soltar Alt: Windows deja cambiar la ventana en primer plano a quien acaba de "teclear"
        [C6DWin]::keybd_event(0x12, 0, 0, [IntPtr]::Zero)
        [C6DWin]::keybd_event(0x12, 0, 2, [IntPtr]::Zero)
        # colas de entrada unidas (nuestra, la de la ventana en primer plano y la de la ventana destino): asi SetActiveWindow
        # y SetFocus funcionan sobre otro proceso
        $a1 = $false; $a2 = $false
        if (-not $hung -and $fgThread -ne 0 -and $fgThread -ne $me) { $a1 = [C6DWin]::AttachThreadInput($me, $fgThread, $true) }
        if (-not $hung -and $tgThread -ne 0 -and $tgThread -ne $me -and $tgThread -ne $fgThread) { $a2 = [C6DWin]::AttachThreadInput($me, $tgThread, $true) }
        # arriba del todo en el orden de dibujo (encima y luego normal: no se queda "siempre encima")
        [void][C6DWin]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0043)
        [void][C6DWin]::SetWindowPos($h, [IntPtr](-2), 0, 0, 0, 0, 0x0043)
        [void][C6DWin]::BringWindowToTop($h)
        $ok = [C6DWin]::SetForegroundWindow($h)
        if (-not $hung) {
            [void][C6DWin]::SetActiveWindow($h)
            [void][C6DWin]::SetFocus($h)
        }
        if ($a2) { [void][C6DWin]::AttachThreadInput($me, $tgThread, $false) }
        if ($a1) { [void][C6DWin]::AttachThreadInput($me, $fgThread, $false) }
        Start-Sleep -Milliseconds 150
        $got = Done $h
        Note ('intento 1 (Alt + colas unidas + SetForegroundWindow/SetActiveWindow/SetFocus): devuelve ' + $ok + ', primer plano=' + [C6DWin]::GetForegroundWindow() + ' (conseguido=' + $got + ', activa y con foco=' + (ActiveIn $h) + ')')
        if (-not $got) {
            # intento 2: el mismo camino que Alt+Tab
            [C6DWin]::keybd_event(0x12, 0, 0, [IntPtr]::Zero)
            [C6DWin]::keybd_event(0x12, 0, 2, [IntPtr]::Zero)
            [C6DWin]::SwitchToThisWindow($h, $true)
            Start-Sleep -Milliseconds 200
            $got = Done $h
            Note ('intento 2 (SwitchToThisWindow, como Alt+Tab): primer plano=' + [C6DWin]::GetForegroundWindow() + ', activa y con foco=' + $got)
        }
        # el raton: si el puntero esta fuera de la ventana (otra pantalla), se lleva a su centro para que la vista con raton,
        # los clics y la rueda vayan a esta instancia
        try {
            $r = New-Object C6DWin+RECT
            $pt = New-Object C6DWin+POINT
            if ([C6DWin]::GetWindowRect($h, [ref]$r) -and [C6DWin]::GetCursorPos([ref]$pt)) {
                $inside = ($pt.X -ge $r.Left) -and ($pt.X -lt $r.Right) -and ($pt.Y -ge $r.Top) -and ($pt.Y -lt $r.Bottom)
                if (-not $inside -and $r.Right -gt $r.Left -and $r.Bottom -gt $r.Top) {
                    [void][C6DWin]::ClipCursor([IntPtr]::Zero)          # la otra instancia pudo dejar el puntero encerrado en su ventana
                    $cx = [int](($r.Left + $r.Right) / 2); $cy = [int](($r.Top + $r.Bottom) / 2)
                    [void][C6DWin]::SetCursorPos($cx, $cy)
                    Note ('raton llevado al centro de la ventana (' + $cx + ', ' + $cy + ')')
                }
            }
        } catch { Note ('raton: ' + $_.Exception.Message) }
        if (-not $got) { Note 'AVISO: Windows no dejo activar la ventana (si DCS va como administrador, el vigilante tambien tiene que ir como administrador)' }
    }

    # Proceso que tiene abierto un puerto UDP en 127.0.0.1 (el de ordenes del control remoto de esa instancia).
    # No depende de la linea de comandos, que Windows no deja leer si DCS se ejecuta como administrador y el vigilante no.
    function PidOfUdpPort([int]$port) {
        try {
            $e = @(Get-NetUDPEndpoint -LocalPort $port -ErrorAction Stop | Where-Object { $_.LocalAddress -eq '127.0.0.1' -or $_.LocalAddress -eq '0.0.0.0' })
            if ($e.Count -gt 0) { return [int]$e[0].OwningProcess }
        } catch {}
        try {
            foreach ($l in (netstat -ano -p UDP)) {
                if ($l -match ('^\s*UDP\s+(127\.0\.0\.1|0\.0\.0\.0):' + $port + '\s+\S+\s+(\d+)\s*$')) { return [int]$Matches[2] }
            }
        } catch {}
        return 0
    }

    # Puertos UDP que el proceso tiene abiertos en 127.0.0.1 (el de ordenes del control remoto dice que instancia es)
    function UdpPortsOf([int]$procId) {
        $ports = @()
        try {
            $ports = @(Get-NetUDPEndpoint -OwningProcess $procId -ErrorAction Stop | Where-Object { $_.LocalAddress -eq '127.0.0.1' -or $_.LocalAddress -eq '0.0.0.0' } | ForEach-Object { [int]$_.LocalPort })
        } catch {
            try {
                foreach ($l in (netstat -ano -p UDP)) {
                    if ($l -match '^\s*UDP\s+(127\.0\.0\.1|0\.0\.0\.0):(\d+)\s+\S+\s+(\d+)\s*$' -and [int]$Matches[3] -eq $procId) { $ports += [int]$Matches[2] }
                }
            } catch {}
        }
        return ($ports | Sort-Object -Unique)
    }
    # Ventana en primer plano: si cambia, se anota en el archivo -Focus que instancia de DCS es (o que no es DCS)
    # reloj en ms que no da la vuelta (Environment.TickCount es negativo tras 24,9 dias sin reiniciar Windows y las cuentas fallaban)
    $clock = [Diagnostics.Stopwatch]::StartNew()
    $focusPid = -1; $focusRetryUntil = 0; $focusNextTry = 0; $focusSeq = 0; $actCount = 0; $focusForce = $false
    function FocusCheck {
        if ($Focus -eq '') { return }
        $dummy = [uint32]0
        $fgw = [C6DWin]::GetForegroundWindow()
        if ($fgw -eq [IntPtr]::Zero) { return }
        [void][C6DWin]::GetWindowThreadProcessId($fgw, [ref]$dummy)
        $fpid = [int]$dummy
        $now = [long]$clock.ElapsedMilliseconds
        # misma ventana: nada que hacer, salvo que aun no se supiera su puerto (se vuelve a mirar cada segundo)
        if (-not $script:focusForce -and $fpid -eq $script:focusPid -and ($now -ge $script:focusRetryUntil -or $now -lt $script:focusNextTry)) { return }
        $script:focusForce = $false
        $line = ''
        $p = $null
        try { $p = Get-Process -Id $fpid -ErrorAction Stop } catch {}
        if ($null -ne $p -and $p.ProcessName -ieq 'DCS') {
            $mp = ModPortOf $p (RegPorts)
            $ports = $(if ($mp -gt 0) { @($mp) } else { @(UdpPortsOf $fpid) })
            $line = ('{0} dcs=1 pid={1} inst={2} ports={3}' -f [DateTime]::UtcNow.Ticks, $fpid, ((InstanceOf $p) -replace '\s', '_'), ($ports -join ','))
            # recien arrancado (el hook del mod abre su puerto unos 30-40 s despues): se vuelve a mirar cada segundo durante 2 minutos
            if ($ports.Count -eq 0) {
                if ($fpid -ne $script:focusPid) { $script:focusRetryUntil = $now + 120000 }
                $script:focusNextTry = $now + 1000
            } else { $script:focusRetryUntil = 0 }
        } else {
            $line = ('{0} dcs=0 pid={1}' -f [DateTime]::UtcNow.Ticks, $fpid)
            $script:focusRetryUntil = 0
        }
        if ($fpid -ne $script:focusPid) { $script:focusSeq++; Note ('ventana activa: ' + ($line -replace '^\d+ ', '')) }
        $line += (' seq=' + $script:focusSeq + ' act=' + $script:actCount)
        $script:focusPid = $fpid
        try { [IO.File]::WriteAllText($Focus, $line) } catch {}
    }

    function SwitchNow([string]$signal) {
        $procs = @(Get-Process -Name DCS -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne [IntPtr]::Zero } | Sort-Object Id)
        $fg = [C6DWin]::GetForegroundWindow()
        $target = ''
        $port = 0
        $reg = RegPorts
        if ($signal -match 'index=(\d+)') {
            # la n-esima instancia: por su puerto de ordenes (la 1 = el mas bajo); las que no lo han dicho, despues, por su carpeta
            $n = [int]$Matches[1]
            $ord = @($procs | Sort-Object @{ Expression = { $m = ModPortOf $_ $reg; if ($m -gt 0) { $m } else { 99999 } } }, @{ Expression = { (InstanceOf $_).ToLower() } })
            if ($n -lt 1 -or $n -gt $ord.Count) { Note ('senal: no hay instancia ' + $n + ' (ventanas de DCS abiertas: ' + $ord.Count + ')'); return }
            $hit = $ord[$n - 1]
            Note ('senal: instancia ' + $n + ' -> pid ' + $hit.Id + ' (' + (InstanceOf $hit) + ', puerto ' + (ModPortOf $hit $reg) + ') ventana ' + $hit.MainWindowHandle + ' (primer plano=' + $fg + ')')
            BringToFront $hit.MainWindowHandle $fg
            return
        }
        if ($signal -match 'port=(\d+)') { $port = [int]$Matches[1]; $signal = $signal -replace '\s*port=\d+', '' }
        if ($signal -match 'target=([^\r\n]+)') { $target = $Matches[1].Trim() }
        if ($target -ne '' -or $port -gt 0) {
            $hit = $null
            if ($port -gt 0) {
                $op = 0
                foreach ($p in $procs) { if ((ModPortOf $p $reg) -eq $port) { $op = $p.Id } }
                if ($op -eq 0) { $op = PidOfUdpPort $port }
                foreach ($p in $procs) { if ($p.Id -eq $op) { $hit = $p } }
                Note ('senal: puerto ' + $port + ' -> pid ' + $op + $(if ($null -ne $hit) { ' (ventana de DCS encontrada)' } else { ' (no es una ventana de DCS: se busca por la carpeta)' }))
            }
            if ($null -eq $hit -and $target -ne '') {
                foreach ($p in $procs) { if (((InstanceOf $p) -replace '\s', '_') -ieq ($target -replace '\s', '_')) { $hit = $p } }
            }   # el mod publica los espacios como _
            if ($null -eq $hit) { Note ('senal: no hay ninguna ventana de DCS de la instancia ' + $target + ' (DCS abiertos: ' + $procs.Count + ')'); return }
            Note ('senal: instancia ' + $target + ' -> pid ' + $hit.Id + ' ventana ' + $hit.MainWindowHandle + ' (primer plano=' + $fg + ')')
            BringToFront $hit.MainWindowHandle $fg
            return
        }
        if ($procs.Count -lt 2) { Note ('solo hay ' + $procs.Count + ' ventana(s) de DCS: nada que hacer'); return }
        $cur = -1
        for ($k = 0; $k -lt $procs.Count; $k++) { if ($procs[$k].MainWindowHandle -eq $fg) { $cur = $k } }
        $next = $procs[($cur + 1) % $procs.Count]
        Note ('senal: DCS=' + $procs.Count + ' primer plano=' + $fg + ' (indice ' + $cur + ') -> pid ' + $next.Id + ' ventana ' + $next.MainWindowHandle)
        BringToFront $next.MainWindowHandle $fg
    }

    # una senal reciente (menos de 10 s) cuenta: es la pulsacion que hizo lanzar este vigilante
    $last = ReadTrigger
    try { if (((Get-Date) - (Get-Item -LiteralPath $Trigger -ErrorAction Stop).LastWriteTime).TotalSeconds -lt 10) { $last = '' } } catch {}

    $tAlive = 0; $tProc = 0
    while ($true) {
        $t = [long]$clock.ElapsedMilliseconds
        if ($t - $tAlive -ge 1000) {
            $tAlive = $t
            try { [IO.File]::WriteAllText($Alive, [string](Get-Date).Ticks) } catch {}
        }
        if ($t - $tProc -ge 3000) {
            $tProc = $t
            # lo aprendido de un proceso DCS que ya no existe se olvida: Windows reutiliza los pid y otro DCS con el mismo numero
            # se tomaria por la instancia anterior (v0.45.2)
            try {
                $livePids = @(Get-Process -Name DCS -ErrorAction SilentlyContinue | ForEach-Object { $_.Id })
                foreach ($k in @($cmdCache.Keys)) { if ($livePids -notcontains $k) { $cmdCache.Remove($k); $cmdKnown.Remove($k) } }
            } catch {}
            if ($Parent -gt 0) {
                if ($null -eq (Get-Process -Id $Parent -ErrorAction SilentlyContinue)) { Note 'el proceso que lanzo el vigilante (plugin de Touch Portal) ya no existe: el vigilante termina'; break }
            } elseif (-not $Persistent -and @(Get-Process -Name DCS -ErrorAction SilentlyContinue).Count -eq 0) { Note 'ya no hay procesos DCS: el vigilante termina'; break }
        }
        try { FocusCheck } catch { Note ('ventana activa: ' + $_.Exception.Message) }
        $cur = ReadTrigger
        if ($cur -ne '' -and $cur -ne $last) {
            Start-Sleep -Milliseconds 60                  # por si el hook aun estaba escribiendo la senal
            $cur = ReadTrigger
            $last = $cur
            try { SwitchNow $cur } catch { Note ('error al cambiar: ' + $_.Exception.Message) }
        }
        Start-Sleep -Milliseconds 50
    }
} catch {
    Note ('error: ' + $_.Exception.Message)
} finally {
    try { Remove-Item -LiteralPath $Alive -ErrorAction SilentlyContinue } catch {}
    try { $mutex.ReleaseMutex() } catch {}
}
