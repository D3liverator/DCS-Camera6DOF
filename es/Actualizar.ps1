# Camera6DOF - instalar o actualizar el mod (lo lanza Actualizar.cmd; también se puede ejecutar a mano).
# Hecho por Deliverator. Copia la carpeta Scripts del paquete en cada carpeta de DCS de Saved Games (DCS, DCS.openbeta,
# DCS.instancia1...), una sola vez si comparten Scripts por junction; guarda antes una copia de lo que había y quita los
# archivos del mod que esta versión ya no usa. No toca tu Config\Camera6DOF.lua (solo lo copia si no existe).
# Uso: Actualizar.cmd  |  powershell -ExecutionPolicy Bypass -File Actualizar.ps1 [-SavedGames <carpeta>] [-Si]
param([string]$SavedGames = '', [switch]$Si)
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$src = Join-Path (Join-Path $here 'Saved Games') 'DCS'
$logPath = Join-Path ([IO.Path]::GetTempPath()) 'Camera6DOF_Actualizar.log'

function Say([string]$t) { Write-Host $t; try { Add-Content -LiteralPath $logPath -Value ((Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + '  ' + $t) -Encoding UTF8 } catch {} }
function Ask([string]$q) {
    if ($Si) { return $true }
    $r = Read-Host ($q + ' [S/N]')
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
    Say ('=== Camera6DOF: instalar / actualizar (' + $here + ')')
    if (-not (Test-Path -LiteralPath (Join-Path $src 'Scripts'))) { throw ('no encuentro la carpeta del paquete: ' + $src + '. Ejecuta Actualizar.cmd desde la carpeta descomprimida del zip.') }
    $newVer = Version (Join-Path $src 'Scripts')
    Say ('Versión del paquete: v' + $newVer)

    # Saved Games: la carpeta de Windows (puede estar movida a otro disco) o la que se indique
    if ($SavedGames -eq '') {
        try {
            $k = Get-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders' -ErrorAction Stop
            $v = $k.'{4C5C32FF-BB9D-43b0-B5B4-2D72E54EAAA4}'
            if ($v) { $SavedGames = [Environment]::ExpandEnvironmentVariables($v) }
        } catch {}
        if ($SavedGames -eq '' -or -not (Test-Path -LiteralPath $SavedGames)) { $SavedGames = Join-Path $env:USERPROFILE 'Saved Games' }
    }
    if (-not (Test-Path -LiteralPath $SavedGames)) { throw ('no encuentro la carpeta Saved Games: ' + $SavedGames) }
    # carpetas de DCS: las DCS* que tienen Config, Logs o Scripts (DCS, DCS.openbeta, DCS.instancia1...)
    $inst = @(Get-ChildItem -LiteralPath $SavedGames -Directory -Force | Where-Object {
        $_.Name -like 'DCS*' -and ((Test-Path -LiteralPath (Join-Path $_.FullName 'Config')) -or (Test-Path -LiteralPath (Join-Path $_.FullName 'Logs')) -or (Test-Path -LiteralPath (Join-Path $_.FullName 'Scripts')))
    } | Sort-Object Name)
    if ($inst.Count -eq 0) { throw ('no hay ninguna carpeta de DCS en ' + $SavedGames + ' (arranca DCS una vez para que la cree)') }
    Say ('Carpetas de DCS en ' + $SavedGames + ':')
    foreach ($d in $inst) { Say ('  ' + $d.Name + '   (instalada: ' + $(if ($v = Version (Join-Path $d.FullName 'Scripts')) { 'v' + $v } else { 'no' }) + ')') }

    if (Get-Process -Name 'DCS' -ErrorAction SilentlyContinue) {
        Say 'AVISO: DCS está abierto. El mod nuevo se cargará al reiniciar DCS.'
        if (-not (Ask '¿Seguir igualmente?')) { Say 'Cancelado.'; exit 1 }
    }
    if (-not (Ask ('¿Instalar Camera6DOF v' + $newVer + ' en todas estas carpetas? (N = elegir una a una)'))) {
        $inst = @($inst | Where-Object { Ask ('  ¿En ' + $_.Name + '?') })
        if ($inst.Count -eq 0) { Say 'Cancelado: ninguna carpeta elegida.'; exit 1 }
    }
    Say ('Se instala en: ' + (($inst | ForEach-Object { $_.Name }) -join ', '))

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
            Say ('[' + $d.Name + '] Scripts es la misma carpeta que la de ' + $done[$real.ToLower()] + ' (junction): ya está copiada.')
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
                Say ('[' + $d.Name + '] Copia de la versión anterior en ' + $bak)
            }
            # archivos del mod que esta versión ya no usa (DCS ejecuta cualquier .lua de Hooks: los viejos no se pueden quedar)
            $gone = @()
            if (Test-Path -LiteralPath $mod) {
                foreach ($f in (Get-ChildItem -LiteralPath $mod -File)) { if ($modFiles -notcontains $f.Name) { Remove-Item -LiteralPath $f.FullName -Force; $gone += $f.Name } }
            }
            if (Test-Path -LiteralPath $hooks) {
                foreach ($f in (Get-ChildItem -LiteralPath $hooks -File -Filter 'Camera6DOF*')) { if ($f.Name -ne 'Camera6DOF-hook.lua') { Remove-Item -LiteralPath $f.FullName -Force; $gone += ('Hooks\' + $f.Name) } }
            }
            if ($gone.Count -gt 0) { Say ('[' + $d.Name + '] Quitados (ya no se usan): ' + ($gone -join ', ')) }
            # copia la version nueva
            New-Item -ItemType Directory -Path $mod -Force | Out-Null
            New-Item -ItemType Directory -Path $hooks -Force | Out-Null
            foreach ($n in $modFiles) { Copy-Item -LiteralPath (Join-Path $srcMod $n) -Destination (Join-Path $mod $n) -Force }
            Copy-Item -LiteralPath $srcHook -Destination (Join-Path $hooks 'Camera6DOF-hook.lua') -Force
            Say ('[' + $d.Name + '] Scripts copiada: ' + ($modFiles.Count + 1) + ' archivos (v' + (Version $scripts) + ')')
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
                Say ('[' + $d.Name + '] Export.lua: quitada la línea del mod (ya no hace falta: el mod corre en el hook). Copia en ' + $bakE)
            }
        }
        # configuracion: la tuya no se toca; si no hay, la del paquete
        $cfgDir = Join-Path $d.FullName 'Config'
        $cfg = Join-Path $cfgDir 'Camera6DOF.lua'
        if (Test-Path -LiteralPath $cfg) {
            Say ('[' + $d.Name + '] Config\Camera6DOF.lua: la tuya se queda como está (las opciones que ya no existan, el mod las ignora; el configurador las quita al guardar).')
        } else {
            New-Item -ItemType Directory -Path $cfgDir -Force | Out-Null
            Copy-Item -LiteralPath (Join-Path (Join-Path $src 'Config') 'Camera6DOF.lua') -Destination $cfg
            Say ('[' + $d.Name + '] Config\Camera6DOF.lua: no había; copiada la del paquete.')
            if ($d.Name -ne 'DCS' -and $d.Name -ne 'DCS.openbeta') {
                Say ('[' + $d.Name + '] AVISO: si usas varias instancias de DCS a la vez, cambia udp_port en este Camera6DOF.lua (por ejemplo 47614): cada instancia necesita el suyo.')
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
            if ($vn -ne $vi) { Say ('Touch Portal: el plugin instalado es la versión ' + $vi + ' y el del paquete la ' + $vn + ': reimporta TouchPortal\Camera6DOF.tpp.') }
            else { Say 'Touch Portal: el plugin está al día.' }
        }
    } catch { Say ('Touch Portal: no se pudo comprobar el plugin (' + $_.Exception.Message + ')') }

    Say ('Listo. Arranca DCS: en Logs\Camera6DOF_Hook.log, al empezar la misión, debe salir «motor (hook): arrancado» (v' + $newVer + '). Registro: ' + $logPath)
    exit 0
} catch {
    Say ('ERROR: ' + $_.Exception.Message)
    exit 2
}
