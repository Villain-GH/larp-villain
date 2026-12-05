![The playable character at the mirror](docs/mirror.jpg)

# larp-villain

The full larp build with first person, a speedometer (round dial with NOS and fuel or charge bars), the Manual 6 gearbox, mouse and keyboard play, working TV and phone call audio and the water fix, plus fixes for AMD cards. It is the exact tree that was built and played under Proton on AMD (RADV) with the Wine host. Everything below the line is the upstream README.

![The speedometer dial with the NOS and fuel bars](docs/speedometer-dial.png)

Each mod has a flag, an environment variable of the process that starts `larp.exe`. All the mods are on by default; set the flag to turn one off.

| mod | on | off | default |
| --- | --- | --- | --- |
| First person (View's fourth step) | unset, or `LARP_FIRST_PERSON=1` | `LARP_FIRST_PERSON=0` | on |
| Speedometer | unset or `LARP_SPEEDOMETER=mph`; `kmh` for km/h | `LARP_SPEEDOMETER=off` | on, mph |
| Manual 6 gearbox | unset: installed, starts automatic; B+X in game toggles manual; `LARP_MANUAL=1` starts in manual | `LARP_MANUAL=0` (or `off`) removes the hook | on |
| Mouse and keyboard (mouse look, WASD, key pictures for the prompts; controls in `KEYBOARD.txt`) | unset, or `LARP_KEYBOARD=1` | `LARP_KEYBOARD=0` | on |

Speedometer options: `LARP_SPEEDOMETER_SCALE=1.3` (size multiplier), `LARP_SPEEDOMETER_LAYOUT=dial|man6` (round dial, or the Manual 6 box), `LARP_SPEEDOMETER_DEMO=1` (show it on foot with made-up values).

Other flags: `LARP_VIEW_HEAP=uncapped` keeps the larger host view heap (the default is the portable 1,000,000 views, which the replacement shaders need on AMD); `LARP_UPSCALER` and `LARP_FRAME_GENERATOR` are the F10 options (the frame generator defaults to `off`).

## Patched vkd3d-proton (Linux, AMD RADV)

On Linux the host D3D12 is vkd3d-proton. AMD cards on Mesa RADV need two patches to it, which `patches/` holds: `vkd3d-proton-wave32.patch` (caps `WaveLaneCountMax` to 32 when `VKD3D_FORCE_WAVE32=1`, so compute shaders are not dropped) and `dxil-spirv-typed-uav-coherence.patch` (marks typed UAV buffers coherent: without it the playable character's face is slack and twitchy on RADV). The release zip carries the prebuilt `d3d12.dll` and `d3d12core.dll` in `linux/vkd3d-proton/`, built from vkd3d-proton at `71cae091b065` (its `subprojects/dxil-spirv` at `b540c8a2484e`) with those two patches; vkd3d-proton is LGPL-2.1 (its `LICENSE` is beside the DLLs). To use them copy both DLLs next to `larp.exe` in `bin\` and start with `VKD3D_FORCE_WAVE32=1` and `VKD3D_CONFIG=dxr11,no_descriptor_heap`. Do not put them in a Windows package: there the system D3D12 is used.

Test switches, all off by default and for debugging only: `LARP_F16_ROUND`, `LARP_DISPATCH_BARRIER`, `LARP_HEAP_PASS_EVERY_LIST`, `LARP_HEAP_UAV_WRITES`, `LARP_REFRESH_WHOLE`, `LARP_LOG_PROGRAMS=1` (log each program's first run and each pipeline the title creates).

## Building on Linux (cross-compile for Windows, run under Proton)

Needs Rust with the `x86_64-pc-windows-msvc` target, `clang-cl`, `lld-link`, `llvm-lib` and an MSVC plus Windows SDK sysroot. `build-linux.sh` does the build:

    MSVC_SDK=/path/to/sysroot ./build-linux.sh

The replacement shaders (`shaders/replace`) are compiled during the build with dxc (the DirectX Shader Compiler). `build-linux.sh` uses the one `DXC=/path/to/dxc` names, else one on the path, else downloads the pinned release into `deps/dxc` (checksum checked; `DXC_FETCH=0` downloads nothing). A plain `cargo build` fails with "dxc did not start: No such file or directory ... name the compiler in DXC" when there is none. If you cannot use dxc, unpack the release zip's `bin/shader-replace` into `target/shader-replace` first: the build then finds the compiled files newer than the sources and skips dxc.

The result is `target/x86_64-pc-windows-msvc/release/larp.exe`. Run it with Wine or Proton the way the upstream instructions describe, with the switches above set. The first start builds every host pipeline (about 10 minutes, with a cache of tens of GB); later starts take seconds. Keep the cache directory (`LARP_CACHE_DIR`) between runs.

Known issue: phone audio does not work.

## Running on Linux

This repository has no launcher of its own. The easiest way is larp-linux's `launch-linux.sh` (from the [larp-linux repository](https://radicle.network/nodes/iris.radicle.network/rad:z2tadPKSM3uTodtWFW6Fxwco7aksS), see its `README-LINUX.md`): it finds Proton, sets up the Wine prefix, installs the patched vkd3d-proton it ships (the same DLLs as in the release zip) and sets Wave32. Check out larp-linux, then from its folder:

    GAME_DIR=/path/to/the/game LARP_EXE=/path/to/larp-villain/target/x86_64-pc-windows-msvc/release/larp.exe ./launch-linux.sh

`LARP_EXE` names the build to run (or the release zip's `bin/larp.exe`, with its `shader-replace` folder beside it). The launcher clears every `LARP_*` variable of your shell, so the mods run with their defaults (all on); put a flag in the launcher's environment handling only if you edit it. Not tested here with this build; the vkd3d-proton step is what the face fix depends on.

## From GIMZZY's larp build

Taken from GIMZZY's larp build (GPL-3.0-or-later, see `NOTICE-GIMZZY.txt`, which also carries GIMZZY's attribution term; this is a modified version): **TV and phone call audio** (the audio DSP's convolution is computed on the CPU; `LARP_DSP_CONVOLVE=0` turns it off, `LARP_DSP_GAIN` sets its level, default 2), the **water** tile-list fix (black blocks in the water reflection), **mouse and keyboard** play (ported there from Darner, GPL-3.0), and **NVIDIA Streamline frame generation** (F10 > Frame generator > `streamline`, then restart; RTX cards only, off by default, needs the `bin\streamline` folder of GIMZZY's package, which is not included; not tested here). The optional third-party MFG Unlocker (`bin\mfg\MFGUnlocker.dll`) is not included either. F2 frees the mouse pointer.

## Credits

Manual 6 gearbox: jackonick, GPL-3.0-or-later. Speedometer and first person: this fork. The rest as below.

---

# larp

A modified version of [VIctory](https://github.com/Marvisak/VIctory), a
compatibility layer that runs an Xbox Series title natively on Windows from
files the user supplies.

**This repository contains no game files, code or assets.** You need your own
copy of the game. It is not affiliated with or endorsed by the game's
developer or publisher.

## Credits

- **[VIctory](https://github.com/Marvisak/VIctory)** by Marvisak and its
  contributors is the base of everything here. Licensed GPL-3.0-or-later; so
  is this fork.
- **[XCL](https://github.com/ivall/xcl)** by ivall and its contributors
  (GPL-2.0-only) was used as a reference for how the same title behaves under
  another layer. Fixes inspired by it were written anew in VIctory's code.

## Building

Requirements: Windows 10/11 x64, Rust (pinned in `rust-toolchain.toml`), a
C++17 compiler, and `dxc` (the one `DXC` names, else the newest of the Windows
Kits, else `dxc` on the path).

```powershell
cargo build --release -p larp
target\release\larp.exe run <game dir>\<the title's exe> --execute
```

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
