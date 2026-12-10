#!/bin/bash
# Runs larp-villain on Linux under Proton or Wine.
# First run: asks where the game is and where the downloaded larp-villain release is, and remembers both.
#   ./run-linux.sh [seconds]
# Optional environment: GAME_DIR, LARP_VILLAIN (answer the questions without being asked), PROTON_DIR (Proton's
# "files" folder), STATE_DIR (where the prefix, cache, saves and log go; default ~/.local/share/larp-villain),
# FORK=0 (skip the patched vkd3d-proton: the playable character's face is slack and twitchy on AMD without it),
# CONSOLE=series-s, INTRO=1, FRAME_RATE=30|40|60, D3DCOMPILER_47=/path/to/d3dcompiler_47.dll.
# Any LARP_* variable of your shell goes to the program (LARP_FIRST_PERSON=0 and the like).
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
STATE=${STATE_DIR:-$HOME/.local/share/larp-villain}
mkdir -p "$STATE"
conf=$STATE/config
secs=${1:-0}
win() { local p; p=$(realpath "$1"); echo "Z:${p//\//\\}"; }
say() { echo "run-linux.sh: $*"; }
ask() { local a; read -r -e -p "$1 " a; a=${a//\"/}; a=${a/#\~/$HOME}; echo "$a"; }

# What was answered before.
GAME_DIR_SAVED=$(sed -n 's/^game=//p' "$conf" 2>/dev/null | head -n1)
REL_SAVED=$(sed -n 's/^release=//p' "$conf" 2>/dev/null | head -n1)
GAME_DIR=${GAME_DIR:-$GAME_DIR_SAVED}
LARP_VILLAIN=${LARP_VILLAIN:-$REL_SAVED}
D3D_SAVED=$(sed -n 's/^d3dcompiler=//p' "$conf" 2>/dev/null | head -n1)
D3DCOMPILER_47=${D3DCOMPILER_47:-$D3D_SAVED}

# 1. The game: the folder holding game_scarlett_master.exe.
until [ -f "${GAME_DIR:-/nonexistent}/game_scarlett_master.exe" ]; do
  [ -n "${GAME_DIR:-}" ] && say "no game_scarlett_master.exe in $GAME_DIR"
  [ -t 0 ] || { say "set GAME_DIR to the folder with game_scarlett_master.exe"; exit 1; }
  GAME_DIR=$(ask "Folder of the game (the one with game_scarlett_master.exe):")
done

# 2. The downloaded larp-villain: its zip, its unzipped folder, or its larp.exe.
find_exe() {   # prints the larp.exe of a folder (bin/larp.exe or larp.exe, one level down at most)
  local d=$1 f
  for f in "$d/bin/larp.exe" "$d/larp.exe" "$d"/*/bin/larp.exe "$d"/*/larp.exe; do [ -f "$f" ] && { echo "$f"; return; }; done
}
resolve_release() {   # prints the larp.exe that LARP_VILLAIN names, unpacking a zip into the state folder
  local p=$1
  if [ -d "$p" ]; then find_exe "$p"
  elif [ -f "$p" ] && [[ "$p" == *.zip ]]; then
    command -v unzip >/dev/null || { say "unzip is needed to open $p" >&2; return; }
    local out=$STATE/release; rm -rf "$out"; mkdir -p "$out" && unzip -q "$p" -d "$out" && find_exe "$out"
  elif [ -f "$p" ]; then echo "$p"
  fi
}
EXE=$(resolve_release "${LARP_VILLAIN:-/nonexistent}")
until [ -n "${EXE:-}" ] && [ -f "$EXE" ]; do
  [ -n "${LARP_VILLAIN:-}" ] && say "no larp.exe found in $LARP_VILLAIN"
  [ -t 0 ] || { say "set LARP_VILLAIN to the downloaded release (the zip, its folder or its larp.exe)"; exit 1; }
  LARP_VILLAIN=$(ask "The downloaded larp-villain (the zip, the unzipped folder, or larp.exe):")
  EXE=$(resolve_release "$LARP_VILLAIN")
done
# 3. A native 64-bit Microsoft d3dcompiler_47.dll, for host ray tracing: a path, "download" (Microsoft's own, after you accept
#    its licence), or Enter to skip ("skip" is remembered).
BIN0=$(dirname "$EXE")
if [ "${D3DCOMPILER_47:-}" != skip ] && [ ! -f "${D3DCOMPILER_47:-/nonexistent}" ] && [ ! -f "$BIN0/d3dcompiler_47.dll" ]; then
  if [ -t 0 ]; then
    echo "Host ray tracing needs a native 64-bit Microsoft d3dcompiler_47.dll; without one it is off and the lighting is degraded."
    D3DCOMPILER_47=$(ask "Its path, or 'download' to fetch it from Microsoft's Windows SDK package (you accept its licence), or Enter to skip:")
    until [ -z "$D3DCOMPILER_47" ] || [ -f "$D3DCOMPILER_47" ] || [ "$D3DCOMPILER_47" = download ]; do
      say "no file $D3DCOMPILER_47"
      D3DCOMPILER_47=$(ask "Path to d3dcompiler_47.dll, 'download', or Enter to skip:")
    done
    if [ "$D3DCOMPILER_47" = download ]; then
      getter=$HERE/get-d3dcompiler.sh
      [ -x "$getter" ] || { say "get-d3dcompiler.sh is not next to this script; take it from the repository"; getter=; }
      if [ -n "$getter" ] && "$getter" "$STATE/d3dcompiler_47.dll"; then D3DCOMPILER_47=$STATE/d3dcompiler_47.dll
      else say "no d3dcompiler_47.dll downloaded"; D3DCOMPILER_47=skip; fi
    fi
    [ -z "$D3DCOMPILER_47" ] && D3DCOMPILER_47=skip
  else
    D3DCOMPILER_47=skip
  fi
fi
printf 'game=%s\nrelease=%s\nd3dcompiler=%s\n' "$GAME_DIR" "$LARP_VILLAIN" "${D3DCOMPILER_47:-skip}" > "$conf"
BIN=$(dirname "$EXE")
REL=$BIN; [ "$(basename "$BIN")" = bin ] && REL=$(dirname "$BIN")

# 4. Proton or Wine.
if [ -z "${PROTON_DIR:-}" ]; then
  for d in "$HOME"/.steam/root/compatibilitytools.d/*/files "$HOME"/.local/share/Steam/compatibilitytools.d/*/files \
           "$HOME"/.steam/steam/steamapps/common/Proton*/files "$HOME"/.local/share/Steam/steamapps/common/Proton*/files; do
    [ -x "$d/bin/wine" ] && PROTON_DIR=$d
  done
fi
if [ -n "${PROTON_DIR:-}" ]; then
  wine=$PROTON_DIR/bin/wine
  export WINEDLLPATH="$PROTON_DIR/lib/vkd3d:$PROTON_DIR/lib/wine:$PROTON_DIR/lib64/vkd3d:$PROTON_DIR/lib64/wine"
else
  wine=$(command -v wine) || { say "no Proton found: set PROTON_DIR to its files folder (or install wine)"; exit 1; }
fi

export WINEPREFIX=${WINEPREFIX:-$STATE/prefix} WINEDEBUG=-all WINEFSYNC=1 WINEESYNC=1
export WINE_KERNEL_STACK_SIZE=16384 RUST_MIN_STACK=16777216 MESA_SHADER_CACHE_MAX_SIZE=16G
export VKD3D_SHADER_CACHE_PATH=${VKD3D_SHADER_CACHE_PATH:-$STATE/vkd3d-cache}
unset MANGOHUD
mkdir -p "$STATE"/{cache,data,logs} "$VKD3D_SHADER_CACHE_PATH"
[ -d "$WINEPREFIX/drive_c" ] || { say "making the Wine prefix (first run only)"; "$wine" wineboot -u >/dev/null 2>&1; }

# 5. Next to larp.exe: the DXVK dxgi.dll from Proton (the program needs Vulkan-backed DXGI), the patched vkd3d-proton, and a
#    native d3dcompiler_47.dll if there is one (host ray tracing; not shipped, see the README).
ov="mscoree,mshtml=;d3d12,d3d12core,dxgi=n;winmm=n,b"
if [ -n "${PROTON_DIR:-}" ]; then
  for d in "$PROTON_DIR/lib/wine/dxvk/x86_64-windows" "$PROTON_DIR/lib64/wine/dxvk/x86_64-windows"; do
    [ -f "$d/dxgi.dll" ] && { cp -f "$d/dxgi.dll" "$BIN/dxgi.dll"; break; }
  done
fi
[ -f "$BIN/dxgi.dll" ] || say "warning: no DXVK dxgi.dll found next to larp.exe; start-up will probably fail (Proton's lib/wine/dxvk/x86_64-windows/dxgi.dll)"
if [ "${FORK:-1}" = 0 ]; then
  rm -f "$BIN/d3d12.dll" "$BIN/d3d12core.dll"
elif v=$(for d in "$REL/linux/vkd3d-proton" "$HERE/linux/vkd3d-proton"; do [ -f "$d/d3d12.dll" ] && { echo "$d"; break; }; done) && [ -n "$v" ]; then
  cp -f "$v/d3d12.dll" "$v/d3d12core.dll" "$BIN/"
  export VKD3D_FORCE_WAVE32=${VKD3D_FORCE_WAVE32:-1}
  export VKD3D_CONFIG=${VKD3D_CONFIG:-dxr11,no_descriptor_heap}
else
  say "warning: linux/vkd3d-proton not found (release or repository); running without the patched vkd3d-proton"
fi
if [ -f "${D3DCOMPILER_47:-/nonexistent}" ]; then cp -f "$D3DCOMPILER_47" "$BIN/d3dcompiler_47.dll"; fi
if [ -f "$BIN/d3dcompiler_47.dll" ]; then ov="$ov;d3dcompiler_47=n,b"
else say "note: no native d3dcompiler_47.dll (host ray tracing is then off and lighting is degraded); see the README"; fi
export WINEDLLOVERRIDES=$ov

export LARP_CACHE_DIR=$(win "$STATE/cache") LARP_DATA_DIR=$(win "$STATE/data")
export LARP_FRAME_RATE=${FRAME_RATE:-60}
# GIMZZY 4.5.2 package defaults: no flicker on car bumpers and wheels with frame generation; shorter 16-bit float conversion, identical results.
export LARP_SLFG_MATRICES=${LARP_SLFG_MATRICES:-1} LARP_F16_NATIVE=${LARP_F16_NATIVE:-1}
export LARP_DLSS_PATH=$(win "$BIN/dlss") LARP_FSR_PATH=$(win "$BIN/fsr")

a=(run "$(win "$GAME_DIR/game_scarlett_master.exe")" --execute)
[ "${CONSOLE:-}" = series-s ] && a+=(--console series-s)
a+=(--)
[ "${INTRO:-0}" = 1 ] || a+=(-skipToIIS)
log=$STATE/logs/play.log
lim=(); [ "$secs" != 0 ] && lim=(timeout -k 10 "$secs")
cd "$BIN"
[ -s "$log" ] && mv -f "$log" "$STATE/logs/play-prev.log"
say "log $log"
"${lim[@]}" "$wine" "$(win "$EXE")" "${a[@]}" >"$log" 2>&1
say "exit $?"
