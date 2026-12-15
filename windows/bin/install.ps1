# One-step setup of this package on Windows. Started by install.cmd (double-click it). Safe to run again:
# every step keeps what is already set and right.
#
#   1. Clears the "downloaded from the internet" mark Windows puts on every unzipped file.
#   2. Asks for the game's folder (configure.ps1), unless game-dir.txt already names it.
#   3. Downloads DLSS (NVIDIA RTX) or FSR (AMD and others) for the card found (get-missing-files.ps1).
#   4. Asks where the shader cache goes (launch.ps1 -ChooseCache), unless that was answered before.
#   5. Puts a shortcut to series-x.cmd on the desktop.
#
#   install.cmd                                     asks what it needs
#   install.cmd -GameDir D:\GTA6                    the game's folder, not asked
#   install.cmd -Gpu nvidia|amd|all|none            which upscaler files to download (none: skip), not detected
#   install.cmd -Cache default|D:\LarpCache         where the shader cache goes, not asked (default: this folder)
#   install.cmd -From D:\larp-villain-v0.7.0        an earlier larp-villain or Villain-FPS folder: takes its game
#                                                   folder, fov.ini, fp-drivecam.ini, bindings.ini, DLSS/FSR files
#                                                   and shader cache (moved when on the same drive)
#   install.cmd -NoShortcut                         no desktop shortcut
param(
    [string]$GameDir,
    [ValidateSet('', 'nvidia', 'amd', 'all', 'none')][string]$Gpu = '',
    [string]$Cache,
    [string]$From,
    [switch]$NoShortcut
)
$ErrorActionPreference = 'Stop'
$bin = $PSScriptRoot
$here = Split-Path -Parent $bin
$exe = 'game_scarlett_master.exe'

function Step([string]$text) { Write-Host ''; Write-Host "== $text" -ForegroundColor Cyan }

# ---- 0. Where this runs from ----
if (-not [Environment]::Is64BitOperatingSystem) { throw 'This needs 64-bit Windows 10 or 11.' }
$build = [Environment]::OSVersion.Version.Build
if ($build -lt 18363) { Write-Host "Windows build ${build}: Windows 10 1909 (18363) or later is needed for bin\D3D12." -ForegroundColor Yellow }
if ($env:TEMP -and $here.StartsWith($env:TEMP, 'OrdinalIgnoreCase')) {
    throw "This runs from inside the zip ($here). Extract the whole zip first (right-click > Extract All), then run install.cmd from the extracted folder."
}
foreach ($need in 'bin\larp.exe', 'bin\D3D12\D3D12Core.dll', 'series-x.cmd') {
    if (-not (Test-Path -LiteralPath (Join-Path $here $need))) {
        throw "$need is missing from $here. Extract the whole zip again, keeping its folders, and run install.cmd from it."
    }
}
try {
    $probe = Join-Path $here '.write-test'
    Set-Content -LiteralPath $probe -Value '' ; Remove-Item -LiteralPath $probe
} catch {
    throw "Cannot write in $here. Move this folder somewhere you own (not Program Files), as C:\Games\Villain-FPS."
}
Write-Host "package: $here"

# ---- 1. Downloaded-file mark ----
Step 'Unblocking the files'
$n = 0
Get-ChildItem -LiteralPath $here -Recurse -File | ForEach-Object {
    if (Get-Item -LiteralPath $_.FullName -Stream Zone.Identifier -ErrorAction SilentlyContinue) {
        Unblock-File -LiteralPath $_.FullName; $n++
    }
}
Write-Host "$n files unblocked"

# ---- From an earlier package ----
if ($From) {
    Step "Taking settings from $From"
    $From = $From.Trim().Trim('"')
    if (-not (Test-Path -LiteralPath (Join-Path $From 'bin\larp.exe'))) { throw "no bin\larp.exe in ${From}: name the earlier package's folder" }
    $From = (Resolve-Path -LiteralPath $From).Path
    if ($From -eq $here) { throw '-From names this folder' }
    $old = Join-Path $From 'game-dir.txt'
    if (-not $GameDir -and -not (Test-Path (Join-Path $here 'game-dir.txt')) -and (Test-Path $old)) {
        $GameDir = (Get-Content -LiteralPath $old -TotalCount 1).Trim()
    }
    foreach ($f in 'bin\fov.ini', 'bin\fp-drivecam.ini', 'bin\bindings.ini') {
        $src = Join-Path $From $f; $dst = Join-Path $here $f
        if ((Test-Path -LiteralPath $src) -and -not (Test-Path -LiteralPath $dst)) { Copy-Item -LiteralPath $src -Destination $dst; Write-Host "copied $f" }
    }
    # A shader cache built in the old folder: moved here on the same drive (instant), else left and pointed at.
    $oldCache = Join-Path $From 'cache'
    $newCache = Join-Path $here 'cache'
    if (-not $Cache -and (Test-Path -LiteralPath $oldCache) -and -not (Test-Path -LiteralPath $newCache)) {
        if ((Split-Path -Qualifier $From) -eq (Split-Path -Qualifier $here)) {
            Move-Item -LiteralPath $oldCache -Destination $newCache
            Write-Host "shader cache moved to $newCache"
            $Cache = 'default'
        } else {
            $Cache = $oldCache
        }
    }
}

# ---- 2. Game folder ----
Step 'Game folder'
$gameFile = Join-Path $here 'game-dir.txt'
$current = if (Test-Path -LiteralPath $gameFile) { "$(Get-Content -LiteralPath $gameFile -TotalCount 1)".Trim() } else { '' }
if ($GameDir -or -not $current -or -not (Test-Path -LiteralPath (Join-Path $current $exe))) {
    if ($GameDir) { & (Join-Path $bin 'configure.ps1') -GameDir $GameDir } else { & (Join-Path $bin 'configure.ps1') }
} else {
    Write-Host "game folder: $current (kept; configure.cmd changes it)"
}

# ---- 3. DLSS / FSR ----
Step 'Upscaler files (DLSS / FSR)'
if (-not $Gpu) {
    $cards = @(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue | ForEach-Object { "$($_.Name)" })
    $nvidia = @($cards | Where-Object { $_ -match 'NVIDIA' -and $_ -match 'RTX' }).Count -gt 0
    $other = @($cards | Where-Object { $_ -match 'AMD|Radeon|Intel|Arc' }).Count -gt 0
    if ($cards.Count) { Write-Host ("graphics: " + ($cards -join '; ')) }
    $Gpu = if ($nvidia -and $other) { 'all' } elseif ($nvidia) { 'nvidia' } elseif ($other) { 'amd' } else { 'all' }
    Write-Host "downloading the files for: $Gpu (install.cmd -Gpu nvidia|amd|all|none picks another)"
}
if ($Gpu -eq 'none') {
    Write-Host 'skipped: the game runs without them, only DLSS/FSR are not offered in F10'
} else {
    # Its own process: get-missing-files.ps1 ends with exit.
    $fetch = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $bin 'get-missing-files.ps1'), '-Only', $Gpu)
    if ($From) { $fetch += @('-From', $From) }
    & powershell @fetch
    if ($LASTEXITCODE -ne 0) {
        Write-Host 'Some upscaler files did not download. The game still runs; run get-missing-files.cmd later to retry.' -ForegroundColor Yellow
    }
}

# ---- 4. Shader cache ----
Step 'Shader cache'
$pick = Join-Path $env:APPDATA 'GimzzyLarp\cache-dir.txt'
if ($Cache) {
    $value = if ($Cache -eq 'default') { 'default' } elseif ($From -and $Cache -eq (Join-Path $From 'cache')) { $Cache } else {
        $c = $Cache.Trim().Trim('"')
        if ($c -notmatch '^[A-Za-z]:\\' -or -not (Test-Path -LiteralPath $c.Substring(0, 3))) { throw "-Cache is default or a full path on a drive that exists, not $Cache" }
        Join-Path $c 'GimzzyLarpCache'
    }
    New-Item -ItemType Directory -Force (Split-Path -Parent $pick) | Out-Null
    Set-Content -LiteralPath $pick -Encoding UTF8 -Value $value
    Write-Host "shader cache: $value"
} elseif (Test-Path -LiteralPath $pick) {
    Write-Host "shader cache: $("$(Get-Content -LiteralPath $pick -TotalCount 1)".Trim()) (kept; change-cache.cmd changes it)"
} else {
    & (Join-Path $bin 'launch.ps1') -ChooseCache
}

# ---- 5. Desktop shortcut ----
if (-not $NoShortcut) {
    Step 'Desktop shortcut'
    $link = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Villain-FPS (Series X).lnk'
    $shell = New-Object -ComObject WScript.Shell
    $s = $shell.CreateShortcut($link)
    $s.TargetPath = Join-Path $here 'series-x.cmd'
    $s.WorkingDirectory = $here
    $s.IconLocation = (Join-Path $bin 'larp.exe') + ',0'
    $s.Save()
    Write-Host "shortcut: $link"
}

Step 'Done'
Write-Host 'Start the game: the desktop shortcut, or series-x.cmd in this folder (series-s.cmd plays as a Series S).'
Write-Host 'The first start compiles shaders: 15 to 25 minutes, once.'
Write-Host 'Mods on/off, speedometer units, frame rate: options.ini.  FOV: bin\fov.ini (created at first start, live).'
