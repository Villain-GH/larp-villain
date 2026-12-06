#!/bin/bash
# Downloads Microsoft's native 64-bit d3dcompiler_47.dll, which host ray tracing needs under Wine (Wine's own copy fails
# on some of the passes). It comes from Microsoft's Windows SDK package on nuget.org; its licence
# (https://aka.ms/WinSDKLicenseURL) is worded for programs that run on a Microsoft operating system, so whether it covers
# use under Wine is for you to judge. Nothing is downloaded until you accept it.
#   ./get-d3dcompiler.sh [output file]       (default: ~/.local/share/larp-villain/d3dcompiler_47.dll)
#   D3DCOMPILER_ACCEPT_LICENSE=1             accept without being asked
set -eu
out=${1:-${STATE_DIR:-$HOME/.local/share/larp-villain}/d3dcompiler_47.dll}
version=10.0.26100.7705
sha=ff455660bee071a744715a9665666fa29c07681579d3d815959a9eec5a556424
url=https://api.nuget.org/v3-flatcontainer/microsoft.windows.sdk.cpp/$version/microsoft.windows.sdk.cpp.$version.nupkg
member=c/Redist/D3D/x64/d3dcompiler_47.dll
if [ -f "$out" ]; then echo "get-d3dcompiler.sh: $out exists"; exit 0; fi
if [ "${D3DCOMPILER_ACCEPT_LICENSE:-}" != 1 ]; then
  [ -t 0 ] || { echo "get-d3dcompiler.sh: set D3DCOMPILER_ACCEPT_LICENSE=1 to accept the Windows SDK licence (https://aka.ms/WinSDKLicenseURL)"; exit 1; }
  echo "This downloads Microsoft's Windows SDK package (about 160 MB) from nuget.org and takes d3dcompiler_47.dll out of it."
  echo "Its licence: https://aka.ms/WinSDKLicenseURL (worded for programs that run on a Microsoft operating system)."
  read -r -p 'Type "I accept" to continue: ' a
  [ "$a" = "I accept" ] || { echo "not accepted; nothing downloaded"; exit 1; }
fi
command -v curl >/dev/null || { echo "get-d3dcompiler.sh: curl is needed"; exit 1; }
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
echo "get-d3dcompiler.sh: downloading $url"
curl -fL --progress-bar -o "$tmp/sdk.nupkg" "$url"
echo "$sha  $tmp/sdk.nupkg" | sha256sum -c - >/dev/null || { echo "get-d3dcompiler.sh: the download does not match its checksum"; exit 1; }
if command -v unzip >/dev/null; then unzip -p "$tmp/sdk.nupkg" "$member" > "$tmp/d3dcompiler_47.dll"
else python3 -c 'import sys,zipfile; sys.stdout.buffer.write(zipfile.ZipFile(sys.argv[1]).read(sys.argv[2]))' "$tmp/sdk.nupkg" "$member" > "$tmp/d3dcompiler_47.dll"; fi
[ "$(head -c2 "$tmp/d3dcompiler_47.dll")" = MZ ] && [ "$(stat -c %s "$tmp/d3dcompiler_47.dll")" -gt 1000000 ] || { echo "get-d3dcompiler.sh: the extracted file is not the DLL"; exit 1; }
mkdir -p "$(dirname "$out")"; mv "$tmp/d3dcompiler_47.dll" "$out"
echo "get-d3dcompiler.sh: wrote $out"
