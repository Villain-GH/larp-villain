#!/bin/bash
# Cross-build larp for Windows on Linux. usage: MSVC_SDK=/path/to/sysroot ./build-linux.sh [cargo subcommand]
set -euo pipefail
root=$(cd "$(dirname "$0")" && pwd)
sdk=${MSVC_SDK:?set MSVC_SDK to the MSVC and Windows SDK sysroot}
sdk=$(realpath "$sdk")   # the flags below need an absolute path
[ -d "$sdk/VC" ] || { echo "no VC folder in $sdk"; exit 1; }
export CARGO_BUILD_TARGET=x86_64-pc-windows-msvc
export CARGO_TARGET_DIR=${CARGO_TARGET_DIR:-$root/target}
export CARGO_TARGET_X86_64_PC_WINDOWS_MSVC_LINKER=lld-link
export CARGO_TARGET_X86_64_PC_WINDOWS_MSVC_RUSTFLAGS="-C target-cpu=x86-64-v3 -Clink-arg=/winsysroot:$sdk"
export CC_x86_64_pc_windows_msvc=clang-cl CXX_x86_64_pc_windows_msvc=clang-cl AR_x86_64_pc_windows_msvc=llvm-lib
# libopus (VODKA's third-party/opus-1.5.2) includes <Intsafe.h>, which the SDK spells intsafe.h: on a case-sensitive file
# system a folder of our own holds that spelling. -march=x86-64-v3: libopus's SSE4.1/AVX2 files, which clang-cl takes the
# MSVC way (no per-file flags); the program needs x86-64-v3 anyway.
shim=$CARGO_TARGET_DIR/case-shim; mkdir -p "$shim"
for h in "$sdk"/Windows\ Kits/10/Include/*/shared/intsafe.h; do [ -f "$h" ] && ln -sfn "$h" "$shim/Intsafe.h"; done
export CFLAGS_x86_64_pc_windows_msvc="--target=x86_64-pc-windows-msvc -Wno-unused-command-line-argument -fuse-ld=lld-link /winsysroot$sdk -march=x86-64-v3 -imsvc $shim"
export CXXFLAGS_x86_64_pc_windows_msvc="$CFLAGS_x86_64_pc_windows_msvc"

# The replacement shaders are compiled at build time with dxc. Use the one DXC names, else one on the
# path, else download the pinned release into deps/dxc (DXC_FETCH=0: download nothing).
if [ -z "${DXC:-}" ] && ! command -v dxc >/dev/null 2>&1; then
  dxc_dir=${DXC_DIR:-$root/deps/dxc}
  dxc_sha=71ee050836a94a9086dd8dfae37c7aa82e7bec55743f4601c3c38d6fb648f005
  if [ ! -x "$dxc_dir/bin/dxc" ]; then
    [ "${DXC_FETCH:-1}" = 0 ] && { echo "no dxc: set DXC=/path/to/dxc"; exit 1; }
    [ "$(uname -m)" = x86_64 ] || { echo "no prebuilt Linux dxc for $(uname -m): set DXC=/path/to/dxc"; exit 1; }
    archive=$(mktemp)
    curl -fL -o "$archive" https://github.com/microsoft/DirectXShaderCompiler/releases/download/v1.10.2611/linux_dxc_2026_11_25.x86_x64.tar.gz
    echo "$dxc_sha  $archive" | sha256sum -c - || { rm -f "$archive"; echo "dxc download did not match its checksum"; exit 1; }
    mkdir -p "$dxc_dir" && tar -xzf "$archive" -C "$dxc_dir" && rm -f "$archive"
  fi
  export DXC=$dxc_dir/bin/dxc
  export LD_LIBRARY_PATH=$dxc_dir/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}
fi
cd "$root"
exec cargo "${1:-build}" --release -j "$(nproc)" -p larp
