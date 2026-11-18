# Camera6DOF - instalar o actualizar el mod (lo lanza Actualizar.cmd; también se puede ejecutar a mano).
# Hecho por Deliverator. Copia la carpeta Scripts del paquete en cada carpeta de DCS de Saved Games (DCS, DCS.openbeta,
# DCS.instancia1...), una sola vez si comparten Scripts por junction; guarda antes una copia de lo que había y quita los
# archivos del mod que esta versión ya no usa. No toca tu Config\Camera6DOF.lua (solo lo copia si no existe).
# Los mensajes salen en español si Windows está en español y en inglés si no (-Idioma es | en lo fuerza).
# Uso: Actualizar.cmd  |  powershell -ExecutionPolicy Bypass -File Actualizar.ps1 [-SavedGames <carpeta>] [-Si] [-Idioma es|en]
param([string]$SavedGames = '', [switch]$Si, [string]$Idioma = '')
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$src = Join-Path (Join-Path $here 'Saved Games') 'DCS'
$logPath = Join-Path ([IO.Path]::GetTempPath()) 'Camera6DOF_Actualizar.log'

function Say([string]$t) { Write-Host $t; try { Add-Content -LiteralPath $logPath -Value ((Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + '  ' + $t) -Encoding UTF8 } catch {} }
$enEsp = $false
try { $enEsp = ((Get-UICulture).TwoLetterISOLanguageName -eq 'es') } catch {}
if ($Idioma -ne '') { $enEsp = ($Idioma -eq 'es') }
# texto en el idioma de los mensajes
function L([string]$es, [string]$en) { if ($enEsp) { return $es } else { return $en } }
function Ask([string]$q) {
    if ($Si) { return $true }
    $r = Read-Host ($q + (L ' [S/N]' ' [Y/N]'))
    return ($r -match '^\s*[sSyY]')
}
function Version([string]$scripts) {
    $p = Join-Path (Join-Path $scripts 'Camera6DOF') 'shared.lua'
    if (-not (Test-Path -LiteralPath $p)) { return $null }
    $m = Select-String -LiteralPath $p -Pattern "M\.VERSION\s*=\s*'([^']+)'" | Select-Object -First 1
    if ($m) { return $m.Matches[0].Groups[1].Value }
    return '?'
}
# carpeta real (si es un junction o un enlace, a donde apunta), para no copiar dos veces en la misma
function RealPath([string]$p) {
    $it = Get-Item -LiteralPath $p -Force
    if ($it.LinkType -and $it.Target) {
        $t = @($it.Target)[0]
        if (-not [IO.Path]::IsPathRooted($t)) { $t = Join-Path (Split-Path -Parent $p) $t }
        return [IO.Path]::GetFullPath($t).TrimEnd('\', '/')
    }
    return [IO.Path]::GetFullPath($p).TrimEnd('\', '/')
}

try {
    Say ((L '=== Camera6DOF: instalar / actualizar (' '=== Camera6DOF: install / update (') + $here + ')')
    if (-not (Test-Path -LiteralPath (Join-Path $src 'Scripts'))) { throw ((L 'no encuentro la carpeta del paquete: ' 'package folder not found: ') + $src + (L '. Ejecuta Actualizar.cmd desde la carpeta descomprimida del zip.' '. Run Install.cmd from the unzipped folder.')) }
    $newVer = Version (Join-Path $src 'Scripts')
    Say ((L 'Versión del paquete: v' 'Package version: v') + $newVer)

    # Saved Games: la carpeta de Windows (puede estar movida a otro disco) o la que se indique
    if ($SavedGames -eq '') {
        try {
            $k = Get-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders' -ErrorAction Stop
            $v = $k.'{4C5C32FF-BB9D-43b0-B5B4-2D72E54EAAA4}'
            if ($v) { $SavedGames = [Environment]::ExpandEnvironmentVariables($v) }
        } catch {}
        if ($SavedGames -eq '' -or -not (Test-Path -LiteralPath $SavedGames)) { $SavedGames = Join-Path $env:USERPROFILE 'Saved Games' }
    }
    if (-not (Test-Path -LiteralPath $SavedGames)) { throw ((L 'no encuentro la carpeta Saved Games: ' 'Saved Games folder not found: ') + $SavedGames) }
    # carpetas de DCS: las DCS* que tienen Config, Logs o Scripts (DCS, DCS.openbeta, DCS.instancia1...)
    $inst = @(Get-ChildItem -LiteralPath $SavedGames -Directory -Force | Where-Object {
        $_.Name -like 'DCS*' -and ((Test-Path -LiteralPath (Join-Path $_.FullName 'Config')) -or (Test-Path -LiteralPath (Join-Path $_.FullName 'Logs')) -or (Test-Path -LiteralPath (Join-Path $_.FullName 'Scripts')))
    } | Sort-Object Name)
    if ($inst.Count -eq 0) { throw ((L 'no hay ninguna carpeta de DCS en ' 'there is no DCS folder in ') + $SavedGames + (L ' (arranca DCS una vez para que la cree)' ' (start DCS once so it creates it)')) }
    Say ((L 'Carpetas de DCS en ' 'DCS folders in ') + $SavedGames + ':')
    foreach ($d in $inst) { Say ('  ' + $d.Name + (L '   (instalada: ' '   (installed: ') + $(if ($v = Version (Join-Path $d.FullName 'Scripts')) { 'v' + $v } else { 'no' }) + ')') }

    if (Get-Process -Name 'DCS' -ErrorAction SilentlyContinue) {
        Say (L 'AVISO: DCS está abierto. El mod nuevo se cargará al reiniciar DCS.' 'WARNING: DCS is running. The new mod will load when DCS is restarted.')
        if (-not (Ask (L '¿Seguir igualmente?' 'Continue anyway?'))) { Say (L 'Cancelado.' 'Cancelled.'); exit 1 }
    }
    if (-not (Ask ((L '¿Instalar Camera6DOF v' 'Install Camera6DOF v') + $newVer + (L ' en todas estas carpetas? (N = elegir una a una)' ' in all these folders? (N = choose one by one)')))) {
        $inst = @($inst | Where-Object { Ask ((L '  ¿En ' '  In ') + $_.Name + '?') })
        if ($inst.Count -eq 0) { Say (L 'Cancelado: ninguna carpeta elegida.' 'Cancelled: no folder chosen.'); exit 1 }
    }
    Say ((L 'Se instala en: ' 'Installing in: ') + (($inst | ForEach-Object { $_.Name }) -join ', '))

    $stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
    $srcScripts = Join-Path $src 'Scripts'
    $srcMod = Join-Path $srcScripts 'Camera6DOF'
    $srcHook = Join-Path (Join-Path $srcScripts 'Hooks') 'Camera6DOF-hook.lua'
    $modFiles = @(Get-ChildItem -LiteralPath $srcMod -File | ForEach-Object { $_.Name })
    $done = @{}
    foreach ($d in $inst) {
        $scripts = Join-Path $d.FullName 'Scripts'
        if (-not (Test-Path -LiteralPath $scripts)) { New-Item -ItemType Directory -Path $scripts | Out-Null }
        $real = RealPath $scripts
        if ($done.ContainsKey($real.ToLower())) {
            Say ('[' + $d.Name + (L '] Scripts es la misma carpeta que la de ' '] Scripts is the same folder as that of ') + $done[$real.ToLower()] + (L ' (junction): ya está copiada.' ' (junction): already copied.'))
        } else {
            $done[$real.ToLower()] = $d.Name
            $mod = Join-Path $scripts 'Camera6DOF'
            $hooks = Join-Path $scripts 'Hooks'
            # copia de lo que había (en Saved Games\Camera6DOF_copias\<fecha>\<carpeta>)
            $bak = Join-Path (Join-Path (Join-Path $SavedGames 'Camera6DOF_copias') $stamp) $d.Name
            $old = @()
            if (Test-Path -LiteralPath $mod) { $old += Get-ChildItem -LiteralPath $mod -File }
            if (Test-Path -LiteralPath $hooks) { $old += Get-ChildItem -LiteralPath $hooks -File -Filter 'Camera6DOF*' }
            if ($old.Count -gt 0) {
                New-Item -ItemType Directory -Path (Join-Path $bak 'Camera6DOF') -Force | Out-Null
                New-Item -ItemType Directory -Path (Join-Path $bak 'Hooks') -Force | Out-Null
                foreach ($f in $old) { Copy-Item -LiteralPath $f.FullName -Destination (Join-Path (Join-Path $bak (Split-Path -Leaf $f.DirectoryName)) $f.Name) -Force }
                Say ('[' + $d.Name + (L '] Copia de la versión anterior en ' '] Backup of the previous version in ') + $bak)
            }
            # archivos del mod que esta versión ya no usa (DCS ejecuta cualquier .lua de Hooks: los viejos no se pueden quedar)
            $gone = @()
            if (Test-Path -LiteralPath $mod) {
                foreach ($f in (Get-ChildItem -LiteralPath $mod -File)) { if ($modFiles -notcontains $f.Name) { Remove-Item -LiteralPath $f.FullName -Force; $gone += $f.Name } }
            }
            if (Test-Path -LiteralPath $hooks) {
                foreach ($f in (Get-ChildItem -LiteralPath $hooks -File -Filter 'Camera6DOF*')) { if ($f.Name -ne 'Camera6DOF-hook.lua') { Remove-Item -LiteralPath $f.FullName -Force; $gone += ('Hooks\' + $f.Name) } }
            }
            if ($gone.Count -gt 0) { Say ('[' + $d.Name + (L '] Quitados (ya no se usan): ' '] Removed (no longer used): ') + ($gone -join ', ')) }
            # copia la version nueva
            New-Item -ItemType Directory -Path $mod -Force | Out-Null
            New-Item -ItemType Directory -Path $hooks -Force | Out-Null
            foreach ($n in $modFiles) {
                # la DLL (c6input.dll) no se puede cambiar con DCS abierto: si es la misma no se toca; si no deja, se avisa y se sigue
                $to = Join-Path $mod $n
                if ($n -like '*.dll') {
                    $from = Join-Path $srcMod $n
                    if ((Test-Path -LiteralPath $to) -and ((Get-FileHash -LiteralPath $to).Hash -eq (Get-FileHash -LiteralPath $from).Hash)) { continue }
                    try { Copy-Item -LiteralPath $from -Destination $to -Force -ErrorAction Stop }
                    catch { Say ('[' + $d.Name + (L '] AVISO: no se ha podido copiar ' '] WARNING: could not copy ') + $n + (L ' (¿DCS abierto?). Cierra DCS y ejecuta Actualizar otra vez. Lo demás sí se ha copiado.' ' (is DCS running?). Close DCS and run Install again. Everything else was copied.')) }
                    continue
                }
                Copy-Item -LiteralPath (Join-Path $srcMod $n) -Destination $to -Force
            }
            Copy-Item -LiteralPath $srcHook -Destination (Join-Path $hooks 'Camera6DOF-hook.lua') -Force
            Say ('[' + $d.Name + (L '] Scripts copiada: ' '] Scripts copied: ') + ($modFiles.Count + 1) + (L ' archivos (v' ' files (v') + (Version $scripts) + ')')
        }
        # la linea del mod en Export.lua: desde la v0.15.0 no hace falta (el mod corre en el hook). Si esta, se quita (con copia);
        # lo demas de Export.lua (otros mods) no se toca
        $exp = Join-Path $scripts 'Export.lua'
        if (Test-Path -LiteralPath $exp) {
            # v0.16.2: se lee y se escribe byte a byte (Latin-1 conserva cada byte tal cual): un Export.lua en ANSI con acentos (una ruta
            # C:\Users\José\... de otro mod) se quedaba con los acentos rotos y ese script dejaba de cargarse. Se conservan el BOM y los
            # finales de linea que tuviera. La linea se reconoce con / o con \ en la ruta.
            $raw = [IO.File]::ReadAllBytes($exp)
            $lat = [Text.Encoding]::GetEncoding(28591)
            $bom = ($raw.Length -ge 3 -and $raw[0] -eq 0xEF -and $raw[1] -eq 0xBB -and $raw[2] -eq 0xBF)
            $txt = $lat.GetString($raw)
            if ($bom) { $txt = $txt.Substring(3) }
            $pat = 'Scripts[\\/]+Camera6DOF[\\/]+export\.lua'
            if ($txt -match $pat) {
                $bakE = Join-Path (Join-Path (Join-Path $SavedGames 'Camera6DOF_copias') $stamp) $d.Name
                New-Item -ItemType Directory -Path $bakE -Force | Out-Null
                Copy-Item -LiteralPath $exp -Destination (Join-Path $bakE 'Export.lua') -Force
                $nl = $(if ($txt -match "`r`n") { "`r`n" } else { "`n" })
                $keep = @($txt -split "`r?`n" | Where-Object { $_ -notmatch $pat })
                while ($keep.Count -gt 0 -and $keep[$keep.Count - 1] -eq '') { if ($keep.Count -eq 1) { $keep = @() } else { $keep = @($keep[0..($keep.Count - 2)]) } }
                $out = ''
                if ($keep.Count -gt 0) { $out = ($keep -join $nl) + $nl }
                $bytes = $lat.GetBytes($out)
                if ($bom) { $bytes = [byte[]](@(0xEF, 0xBB, 0xBF) + $bytes) }
                [IO.File]::WriteAllBytes($exp, $bytes)
                Say ('[' + $d.Name + (L '] Export.lua: quitada la línea del mod (ya no hace falta: el mod corre en el hook). Copia en ' '] Export.lua: removed the line of the mod (no longer needed: the mod runs in the hook). Backup in ') + $bakE)
            }
        }
        # configuracion: la tuya no se toca; si no hay, la del paquete
        $cfgDir = Join-Path $d.FullName 'Config'
        $cfg = Join-Path $cfgDir 'Camera6DOF.lua'
        if (Test-Path -LiteralPath $cfg) {
            Say ('[' + $d.Name + (L '] Config\Camera6DOF.lua: la tuya se queda como está (las opciones que ya no existan, el mod las ignora; el configurador las quita al guardar).' '] Config\Camera6DOF.lua: yours is left as it is (the mod ignores options that no longer exist; the configurator removes them when saving).'))
        } else {
            New-Item -ItemType Directory -Path $cfgDir -Force | Out-Null
            Copy-Item -LiteralPath (Join-Path (Join-Path $src 'Config') 'Camera6DOF.lua') -Destination $cfg
            Say ('[' + $d.Name + (L '] Config\Camera6DOF.lua: no había; copiada la del paquete.' '] Config\Camera6DOF.lua: there was none; copied the one in the package.'))
            if ($d.Name -ne 'DCS' -and $d.Name -ne 'DCS.openbeta') {
                Say ('[' + $d.Name + (L '] AVISO: si usas varias instancias de DCS a la vez, cambia udp_port en este Camera6DOF.lua (por ejemplo 47614): cada instancia necesita el suyo.' '] WARNING: if you run several DCS instances at once, change udp_port in this Camera6DOF.lua (for example 47614): each instance needs its own.'))
            }
        }
    }

    # plugin de Touch Portal: avisa si hay que reimportarlo
    try {
        $tpp = Join-Path (Join-Path $here 'TouchPortal') 'Camera6DOF.tpp'
        $inst2 = $(if ($env:APPDATA) { Join-Path $env:APPDATA 'TouchPortal\plugins\Camera6DOF\entry.tp' } else { '' })
        if ($inst2 -ne '' -and (Test-Path -LiteralPath $tpp) -and (Test-Path -LiteralPath $inst2)) {
            Add-Type -AssemblyName System.IO.Compression.FileSystem
            $z = [IO.Compression.ZipFile]::OpenRead($tpp)
            try {
                $e = $z.Entries | Where-Object { $_.FullName -eq 'Camera6DOF/entry.tp' } | Select-Object -First 1
                $r = New-Object IO.StreamReader($e.Open()); $newTp = $r.ReadToEnd(); $r.Close()
            } finally { $z.Dispose() }
            $vn = [regex]::Match($newTp, '"version"\s*:\s*(\d+)').Groups[1].Value
            $vi = [regex]::Match([IO.File]::ReadAllText($inst2), '"version"\s*:\s*(\d+)').Groups[1].Value
            if ($vn -ne $vi) { Say ((L 'Touch Portal: el plugin instalado es la versión ' 'Touch Portal: the installed plugin is version ') + $vi + (L ' y el del paquete la ' ' and the one in the package is ') + $vn + (L ': reimporta TouchPortal\Camera6DOF.tpp.' ': import TouchPortal\Camera6DOF.tpp again.')) }
            else { Say (L 'Touch Portal: el plugin está al día.' 'Touch Portal: the plugin is up to date.') }
        }
    } catch { Say ((L 'Touch Portal: no se pudo comprobar el plugin (' 'Touch Portal: could not check the plugin (') + $_.Exception.Message + ')') }

    Say ((L 'Listo. Arranca DCS: en Logs\Camera6DOF_Hook.log, al empezar la misión, debe salir «motor (hook): arrancado» (v' 'Done. Start DCS: when the mission starts, Logs\Camera6DOF_Hook.log must show «motor (hook): arrancado» (v') + $newVer + (L '). Registro: ' '). Log: ') + $logPath)
    exit 0
} catch {
    Say ('ERROR: ' + $_.Exception.Message)
    exit 2
}
