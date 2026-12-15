# Starts the game with the program in this folder, in its window, and waits for it to end. Started by
# series-x.cmd (the game sees an Xbox Series X) and series-s.cmd (which passes -SeriesS); both hand on
# -Intro, which keeps the game's intro video.
#
# The game's folder is read from game-dir.txt (configure.cmd writes it), the frame-rate cap, the mods' switches and the
# stream budget from options.ini, both in the package's folder, at each launch. The log stays there too:
# logs\play.log (written anew at each launch). The shader cache goes where configure.cmd asked (kept in
# %APPDATA%\GimzzyLarp\cache-dir.txt, as in GIMZZY's package; change-cache.cmd asks again). The game's saves and settings are in
# %APPDATA%\GimzzyLarp\data, the folder GIMZZY's package uses, so both share them.
param([switch]$Intro, [switch]$SeriesS, [switch]$ChooseCache)
$ErrorActionPreference = 'Stop'
$bin = $PSScriptRoot
$here = Split-Path -Parent $bin

# GIMZZY: where the shader cache goes. Asked before it is first built, and kept in
# %APPDATA%\GimzzyLarp\cache-dir.txt; change-cache.cmd asks again.
$pick = Join-Path $env:APPDATA 'GimzzyLarp\cache-dir.txt'
$local = Join-Path $here 'cache'
$cache = $null
if (-not $ChooseCache -and (Test-Path -LiteralPath $pick)) {
    $saved = "$(Get-Content -LiteralPath $pick -Encoding UTF8 -TotalCount 1)".Trim()
    if ($saved -eq 'default') { $cache = $local }
    elseif ($saved -and (Test-Path -LiteralPath (Split-Path -Qualifier $saved))) { $cache = $saved }
    else { Write-Host "shader cache: the saved folder '$saved' is not there" -ForegroundColor Yellow }
}
if (-not $cache) {
    Write-Host ''
    Write-Host 'Where should the shader cache go? It grows to several GB.' -ForegroundColor Cyan
    Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Free } | ForEach-Object { Write-Host ("  {0}:  {1:N0} GB free" -f $_.Name, ($_.Free / 1GB)) }
    Write-Host "  1. This game folder ($local)"
    Write-Host '  2. Another drive or folder'
    do { $n = "$(Read-Host 'Number (Enter = 1)')".Trim() } until ($n -in '', '1', '2')
    if ($n -eq '2') {
        do {
            $to = "$(Read-Host 'Folder, as D:\LarpCache (Enter = cancel)')".Trim().Trim('"')
            $ok = $to -eq '' -or ($to -match '^[A-Za-z]:\\' -and (Test-Path -LiteralPath $to.Substring(0, 3)))
            if (-not $ok) { Write-Host 'Type a full path on a drive that exists.' }
        } until ($ok)
        if ($to) { $cache = Join-Path $to 'GimzzyLarpCache' }
    }
    if (-not $cache) { $cache = $local }
    # A cache built here before goes along, into an empty folder only.
    if ($cache -ne $local -and (Test-Path -LiteralPath $local) -and -not $cache.StartsWith("$local\", 'OrdinalIgnoreCase') -and -not (Get-ChildItem -LiteralPath $cache -Force -ErrorAction SilentlyContinue)) {
        Write-Host "shader cache: moving what is already built to $cache (can take a few minutes)"
        robocopy $local $cache /E /MOVE /NFL /NDL /NJH /NJS /NP /R:1 /W:1 | Out-Null
        if ($LASTEXITCODE -ge 8) { throw "moving the shader cache failed (robocopy $LASTEXITCODE): it is partly in $local and partly in $cache" }
    }
    New-Item -ItemType Directory -Force (Split-Path -Parent $pick), $cache | Out-Null
    Set-Content -LiteralPath $pick -Encoding UTF8 -Value $(if ($cache -eq $local) { 'default' } else { $cache })
}
Write-Host "shader cache: $cache"
if ($ChooseCache) { exit 0 }


$gameFile = Join-Path $here 'game-dir.txt'
if (-not (Test-Path $gameFile)) { throw 'no game-dir.txt: run install.cmd first' }
$gameDir = (Get-Content $gameFile -TotalCount 1).Trim()
$title = Join-Path $gameDir 'game_scarlett_master.exe'
if (-not (Test-Path $title)) { throw "no game at ${title}: run configure.cmd again" }

# options.ini: `key = value` lines, `;` starts a comment. A key left out keeps the value below.
$ini = Join-Path $here 'options.ini'
$opt = @{ frame_rate = '60'; stream_budget = 'default' }
# The mods' switches: the values each takes, and the environment variable larp.exe reads for it.
$mods = [ordered]@{
    first_person       = @{ Env = 'LARP_FIRST_PERSON'; Values = @{ on = '1'; off = '0' } }
    speedometer        = @{ Env = 'LARP_SPEEDOMETER'; Values = @{ mph = 'mph'; kmh = 'kmh'; off = 'off' } }
    speedometer_layout = @{ Env = 'LARP_SPEEDOMETER_LAYOUT'; Values = @{ dial = 'dial'; man6 = 'man6' } }
    manual_gearbox     = @{ Env = 'LARP_MANUAL'; Values = @{ auto = $null; manual = '1'; off = '0' } }
    fp_drivecam        = @{ Env = 'LARP_FP_DRIVECAM'; Values = @{ on = '1'; off = '0' } }
    fov                = @{ Env = 'LARP_FOV'; Values = @{ on = '1'; off = '0' } }
    mouse_keyboard     = @{ Env = 'LARP_MNK'; Values = @{ on = '1'; off = '0' } }
    ultrawide          = @{ Env = 'LARP_ULTRAWIDE'; Values = @{ on = '1'; off = '0' } }
}
$opt['first_person'] = 'on'; $opt['speedometer'] = 'mph'; $opt['speedometer_layout'] = 'dial'
$opt['speedometer_scale'] = '1.0'; $opt['manual_gearbox'] = 'auto'; $opt['fp_drivecam'] = 'on'
$opt['fov'] = 'on'; $opt['mouse_keyboard'] = 'on'; $opt['ultrawide'] = 'off'
if (Test-Path $ini) {
    foreach ($line in Get-Content $ini) {
        $t = ($line -replace '[;#].*$', '').Trim()
        if (-not $t) { continue }
        $k, $v = $t -split '=', 2 | ForEach-Object { $_.Trim().ToLowerInvariant() }
        if ($null -eq $v -or -not $opt.ContainsKey($k)) { throw "${ini}: not an option: $line" }
        $opt[$k] = $v
    }
}
if ($opt['frame_rate'] -notin '30', '40', '60') {
    throw "${ini}: frame_rate is 30, 40 or 60, not $($opt['frame_rate'])"
}
if ($opt['stream_budget'] -notmatch '^(default|[1-9][0-9]{0,6})$') {
    throw "${ini}: stream_budget is default or a number of MB (as 2000), not $($opt['stream_budget'])"
}
foreach ($k in $mods.Keys) {
    if (-not $mods[$k].Values.ContainsKey($opt[$k])) {
        throw "${ini}: $k is $(($mods[$k].Values.Keys | Sort-Object) -join ', '), not $($opt[$k])"
    }
}
$scale = 0.0
if (-not [double]::TryParse($opt['speedometer_scale'], [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$scale) -or $scale -le 0 -or $scale -gt 5) {
    throw "${ini}: speedometer_scale is a number above 0 and up to 5 (as 1.3), not $($opt['speedometer_scale'])"
}

# Only these switches: none taken over from the shell this is started in.
Get-ChildItem env:LARP_* | ForEach-Object { Remove-Item "env:$($_.Name)" }
$env:LARP_CACHE_DIR = $cache
# Saves and settings: %APPDATA%\GimzzyLarp\data, as in GIMZZY's package. A data folder from an earlier
# version beside this script's folder is copied there the first time (only if the folder is not there yet),
# and left where it is.
$home_ = Join-Path $env:APPDATA 'GimzzyLarp'
$env:LARP_DATA_DIR = Join-Path $home_ 'data'
$oldData = Join-Path $here 'data'
if (-not (Test-Path $env:LARP_DATA_DIR) -and (Test-Path $oldData)) {
    New-Item -ItemType Directory -Force $home_ | Out-Null
    $copy = "$($env:LARP_DATA_DIR).copying"
    if (Test-Path $copy) { Remove-Item -LiteralPath $copy -Recurse -Force }
    Copy-Item -LiteralPath $oldData -Destination $copy -Recurse
    Rename-Item -LiteralPath $copy -NewName 'data'
    Write-Host "saves: copied from $oldData to $($env:LARP_DATA_DIR)"
}
$env:LARP_FRAME_RATE = $opt['frame_rate']
foreach ($k in $mods.Keys) {
    $v = $mods[$k].Values[$opt[$k]]
    if ($null -ne $v) { Set-Item "env:$($mods[$k].Env)" $v }
}
$env:LARP_SPEEDOMETER_SCALE = $scale.ToString([Globalization.CultureInfo]::InvariantCulture)
$env:LARP_DLSS_PATH = Join-Path $bin 'dlss'
$env:LARP_FSR_PATH = Join-Path $bin 'fsr'
# GIMZZY 4.5.2 package defaults: no flicker on car bumpers and wheels with frame generation; shorter 16-bit float conversion, identical results.
$env:LARP_SLFG_MATRICES = '1'
$env:LARP_F16_NATIVE = '1'

$logs = Join-Path $here 'logs'
New-Item -ItemType Directory -Force $env:LARP_CACHE_DIR, $env:LARP_DATA_DIR, $logs | Out-Null
$log = Join-Path $logs 'play.log'
Set-Location $here
$args_ = @('run', "`"$title`"", '--execute')
if ($SeriesS) { $args_ += @('--console', 'series-s') }
if ($opt['stream_budget'] -ne 'default') { $args_ += @('--stream-budget', $opt['stream_budget']) }
$args_ += '--'
if (-not $Intro) { $args_ += '-skipToIIS' }
Write-Host "game: $title, as an Xbox Series $(if ($SeriesS) { 'S' } else { 'X' })"
Write-Host "options.ini: $($opt['frame_rate']) frames a second, stream budget $($opt['stream_budget'])"
Write-Host ("mods: " + (($mods.Keys | ForEach-Object { "$_ $($opt[$_])" }) -join ', ') + ", speedometer_scale $($opt['speedometer_scale'])")
Write-Host "saves: $($env:LARP_DATA_DIR)"
Write-Host "log:  $log"
$p = Start-Process -FilePath (Join-Path $bin 'larp.exe') -ArgumentList $args_ -NoNewWindow -PassThru `
    -RedirectStandardOutput $log -RedirectStandardError "$log.err"
$null = $p.Handle
$p.WaitForExit()
Get-Content "$log.err" | Add-Content $log
Remove-Item -LiteralPath "$log.err"
Write-Host "exit $($p.ExitCode)"
exit $p.ExitCode
