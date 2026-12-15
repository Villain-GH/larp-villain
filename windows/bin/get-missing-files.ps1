# Downloads the files this release does not carry: DLSS, FSR and NVIDIA Streamline. They are NVIDIA's and
# AMD's, under their own licences (see bin\streamline\*.txt once downloaded), and are not part of larp.
# Started by get-missing-files.cmd. Run it again any time: a file that is already there and right is kept.
#
#   get-missing-files.cmd                    asks which cards you play on
#   get-missing-files.cmd -Only nvidia       DLSS, DLSS frame generation, Streamline (RTX cards)
#   get-missing-files.cmd -Only amd          FSR upscaler and FSR frame generation (any card)
#   get-missing-files.cmd -Only all          both
#   get-missing-files.cmd -From D:\GIMZZY    take the files from a GIMZZY package folder (its bin\dlss, bin\fsr,
#                                            bin\streamline) and download only what it lacks
#
# Where the files come from: the AvixWinner/larp-winner repository on GitHub, at one fixed commit, which holds
# GIMZZY's package files byte for byte. Each file is checked against the SHA-256 below; one that does not match
# is thrown away, never used. If the download fails, copy the dlss, fsr and streamline folders from a GIMZZY
# package into bin\ by hand.
param([string]$Only, [string]$From)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$bin = $PSScriptRoot
$base = 'https://raw.githubusercontent.com/AvixWinner/larp-winner/b4db8312a04adc55246066c40eda215cfa1734c4/bin/'

$files = @(
    @{ Group = 'nvidia'; Path = 'dlss\nvngx_dlss.dll'; Sha = 'd00b5b0ab29c3ca101b70c3a5ecb3a01b7ef33766a3383a28a18623083e6123e'; Mb = 59.0; CopyOf = $null },
    @{ Group = 'nvidia'; Path = 'dlss\nvngx_dlssd.dll'; Sha = 'b49435ae346f227feafe7bbe937d88277ea0ee7323975ec06488f377fdb46cee'; Mb = 48.3; CopyOf = $null },
    @{ Group = 'nvidia'; Path = 'dlss\nvngx_dlssg.dll'; Sha = '8d59d49b36410dd6b62fef2503a5871d347415bd85d943fa0848563a95dd50c7'; Mb = 7.5; CopyOf = $null },
    @{ Group = 'nvidia'; Path = 'streamline\sl.common.dll'; Sha = '38eea3b4209afc455636ea372b5933d65fcc13becec6c84d101dcfc4d8648f75'; Mb = 0.8; CopyOf = $null },
    @{ Group = 'nvidia'; Path = 'streamline\sl.dlss.dll'; Sha = '18871eea87c90345da97d8109faa81ea7d5840e8d99b51b55b0e46cfa177f84e'; Mb = 0.4; CopyOf = $null },
    @{ Group = 'nvidia'; Path = 'streamline\sl.dlss_g.dll'; Sha = '3ed9538df724993bea8a050195a6a78b9c8c8a566d5b05ade477aab3c390e90f'; Mb = 0.6; CopyOf = $null },
    @{ Group = 'nvidia'; Path = 'streamline\sl.interposer.dll'; Sha = 'b1d7395aebd7b9722841d64dcf7433680020b6a8e421f851c16d5ba0c2182edf'; Mb = 0.7; CopyOf = $null },
    @{ Group = 'nvidia'; Path = 'streamline\sl.pcl.dll'; Sha = '5698c38e722318681f215c9fe68e45b9bedd51378acc699d8eee26e961e57770'; Mb = 0.4; CopyOf = $null },
    @{ Group = 'nvidia'; Path = 'streamline\sl.reflex.dll'; Sha = '443577e869352436ff7ec8f4d9c90418d3e95368436ce219261e0f4f07a38122'; Mb = 0.4; CopyOf = $null },
    @{ Group = 'nvidia'; Path = 'streamline\license.txt'; Sha = '7b6f23e7d6f3ad6292f9308d2b42cdc3d82ae4e9b2abb55f230279d83bedd43d'; Mb = 0.0; CopyOf = $null },
    @{ Group = 'nvidia'; Path = 'streamline\nis.license.txt'; Sha = 'f80ecfbce8a84a5b4c1c59dc5a9f0ee9cf5a989c9fba3a9486ee874f7595a454'; Mb = 0.0; CopyOf = $null },
    @{ Group = 'nvidia'; Path = 'streamline\nvngx_dlss.license.txt'; Sha = '3027f23ca5a46dd9cb8183fbd522983a86f64d7daac5982912bf9f214671f294'; Mb = 0.0; CopyOf = $null },
    @{ Group = 'nvidia'; Path = 'streamline\reflex.license.txt'; Sha = 'ebf83c07fb3b2939908c3795d887afde3161c89a28ba391724efc784ce1bdabe'; Mb = 0.0; CopyOf = $null },
    @{ Group = 'nvidia'; Path = 'streamline\nvngx_dlss.dll'; Sha = 'd00b5b0ab29c3ca101b70c3a5ecb3a01b7ef33766a3383a28a18623083e6123e'; Mb = 59.0; CopyOf = 'dlss\nvngx_dlss.dll' },
    @{ Group = 'nvidia'; Path = 'streamline\nvngx_dlssg.dll'; Sha = '8d59d49b36410dd6b62fef2503a5871d347415bd85d943fa0848563a95dd50c7'; Mb = 7.5; CopyOf = 'dlss\nvngx_dlssg.dll' },
    @{ Group = 'amd'; Path = 'fsr\amd_fidelityfx_loader_dx12.dll'; Sha = 'e2191d3c0828be45eb8affd4e3ec0378f2293adc345b772a7170edcf3b021ecb'; Mb = 0.0; CopyOf = $null },
    @{ Group = 'amd'; Path = 'fsr\amd_fidelityfx_upscaler_dx12.dll'; Sha = 'aad4fccccb29084a655f9a4f9f613bd22c8c03fb4a0f8840148cc6543b4ccace'; Mb = 57.7; CopyOf = $null },
    @{ Group = 'amd'; Path = 'fsr\amd_fidelityfx_framegeneration_dx12.dll'; Sha = 'e6843252f58b0341a0d80f6a20bc0d840643ee95bc48c22cac08745344577bb6'; Mb = 29.7; CopyOf = $null }
)

if (-not (Test-Path (Join-Path $bin 'larp.exe'))) { throw "no larp.exe in ${bin}: keep this file in the package's bin folder" }

if (-not $Only) {
    Write-Host 'Which files do you need?'
    Write-Host '  1  NVIDIA RTX card: DLSS, DLSS frame generation, Streamline  (about 120 MB)'
    Write-Host '  2  AMD card, or any card: FSR upscaler and frame generation  (about 87 MB)'
    Write-Host '  3  both'
    $answer = (Read-Host 'Number [3]').Trim()
    $Only = switch ($answer) { '1' { 'nvidia' } '2' { 'amd' } default { 'all' } }
}
if ($Only -notin 'nvidia', 'amd', 'all') { throw "-Only is nvidia, amd or all, not '$Only'" }

function Test-File([string]$path, [string]$sha) {
    (Test-Path -LiteralPath $path) -and ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -eq $sha)
}

$kept = 0; $got = 0; $failed = @()
foreach ($f in $files) {
    if ($Only -ne 'all' -and $f.Group -ne $Only) { continue }
    $dest = Join-Path $bin $f.Path
    if (Test-File $dest $f.Sha) { $kept++; continue }
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dest) | Out-Null
    $part = $dest + '.part'
    Remove-Item -LiteralPath $part -Force -ErrorAction SilentlyContinue
    # The same file may already be here under another name (Streamline's DLSS DLLs are the dlss folder's).
    $twin = if ($f.CopyOf) { Join-Path $bin $f.CopyOf } else { $null }
    try {
        if ($twin -and (Test-File $twin $f.Sha)) {
            Copy-Item -LiteralPath $twin -Destination $part
        } elseif ($From -and (Test-File (Join-Path (Join-Path $From 'bin') $f.Path) $f.Sha)) {
            Copy-Item -LiteralPath (Join-Path (Join-Path $From 'bin') $f.Path) -Destination $part
        } else {
            $url = $base + ($f.Path -replace '\\', '/')
            Write-Host ("downloading {0} ({1} MB)" -f $f.Path, $f.Mb)
            Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $part
        }
        if (-not (Test-File $part $f.Sha)) { throw 'the file is not the one expected (SHA-256 differs)' }
        Move-Item -LiteralPath $part -Destination $dest -Force
        $got++
    } catch {
        Remove-Item -LiteralPath $part -Force -ErrorAction SilentlyContinue
        Write-Host ("FAILED {0}: {1}" -f $f.Path, $_.Exception.Message) -ForegroundColor Red
        $failed += $f.Path
    }
}

Write-Host ''
Write-Host ("{0} downloaded or copied, {1} already there and right, {2} failed." -f $got, $kept, $failed.Count)
if ($failed.Count) {
    Write-Host 'Run this again, or copy the dlss, fsr and streamline folders from a GIMZZY package into bin\ by hand.'
    exit 1
}
Write-Host 'Done. In the game: F10 menu, the upscaler (DLSS or FSR) and frame generation.'
