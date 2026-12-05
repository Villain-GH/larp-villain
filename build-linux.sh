#!/bin/bash
# Cross-build larp for Windows on Linux. usage: MSVC_SDK=/path/to/sysroot ./build-linux.sh [cargo subcommand]
set -euo pipefail
root=$(cd "$(dirname "$0")" && pwd)
sdk=${MSVC_SDK:?set MSVC_SDK to the MSVC and Windows SDK sysroot}
[ -d "$sdk/VC" ] || { echo "no VC folder in $sdk"; exit 1; }
export CARGO_BUILD_TARGET=x86_64-pc-windows-msvc
export CARGO_TARGET_DIR=${CARGO_TARGET_DIR:-$root/target}
export CARGO_TARGET_X86_64_PC_WINDOWS_MSVC_LINKER=lld-link
export CARGO_TARGET_X86_64_PC_WINDOWS_MSVC_RUSTFLAGS="-C target-cpu=x86-64-v3 -Clink-arg=/winsysroot:$sdk"
export CC_x86_64_pc_windows_msvc=clang-cl CXX_x86_64_pc_windows_msvc=clang-cl AR_x86_64_pc_windows_msvc=llvm-lib
export CFLAGS_x86_64_pc_windows_msvc="--target=x86_64-pc-windows-msvc -Wno-unused-command-line-argument -fuse-ld=lld-link /winsysroot$sdk"
export CXXFLAGS_x86_64_pc_windows_msvc="$CFLAGS_x86_64_pc_windows_msvc"
cd "$root"
exec cargo "${1:-build}" --release -j "$(nproc)" -p larp
