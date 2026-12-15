#!/bin/bash
# Packages the complete Windows release: the files of an earlier release zip (Agility SDK, runtimes, Menyoo,
# Protagonist Swap, shader-replace, licences), this checkout's larp.exe, and windows/ (install.cmd, launch
# scripts, options.ini, START-HERE.txt). Text files for Windows get CRLF line ends.
#
#   scripts/package-windows.sh <base-release.zip> <name> [out-dir]
#   scripts/package-windows.sh dist/larp-villain-v0.8.0-windows-x64.zip Villain-FPS-v1.0.1-windows-x64
#
# Writes <out-dir>/<name>.zip (top folder <name>) and prints its SHA-256. out-dir defaults to dist/.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
base=$(realpath "${1:?base release zip}")
name=${2:?package name}
out=$(realpath -m "${3:-$root/dist}")
exe=$root/target/x86_64-pc-windows-msvc/release/larp.exe
[ -f "$exe" ] || { echo "no $exe: run build-linux.sh first"; exit 1; }
command -v zip >/dev/null || { echo "zip is not installed"; exit 1; }

work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
unzip -q "$base" -d "$work/base"
top=$(find "$work/base" -mindepth 1 -maxdepth 1 -type d | head -1)
[ -f "$top/bin/D3D12/D3D12Core.dll" ] || { echo "$base: no bin/D3D12/D3D12Core.dll under one top folder"; exit 1; }
pkg=$work/$name
mv "$top" "$pkg"

cp "$exe" "$pkg/bin/larp.exe"
cp -r "$root/windows/." "$pkg/"
cp "$root/README.md" "$pkg/README.txt"
rm -f "$pkg/game-dir.txt"; rm -rf "$pkg/logs" "$pkg/cache"

# CRLF for what Notepad and cmd.exe read (cmd.exe mis-reads labels in LF-only batch files).
find "$pkg" -maxdepth 2 -type f \( -name '*.cmd' -o -name '*.ps1' -o -name '*.ini' -o -name '*.txt' \) \
    -not -path '*/menyooStuff/*' -print0 | xargs -0 sed -i 's/\r$//; s/$/\r/'

mkdir -p "$out"
rm -f "$out/$name.zip"
(cd "$work" && zip -qr -X "$out/$name.zip" "$name")
(cd "$out" && sha256sum "$name.zip")
