![First person view](docs/first-person.jpg)

# larp-villain

The full larp build, built on GIMZZY larp 4.5.1 (source from `GimzzyLarp-v4.5.1.zip`), with first person, a first-person driving camera, a speedometer (round dial with NOS and fuel or charge bars), the Manual 6 gearbox with a clutch, mouse and keyboard play, working TV and phone call audio and the water fix, plus fixes for AMD cards. It is the exact tree that was built and played under Proton on AMD (RADV) with the Wine host. Everything below the line is the upstream README.

![The speedometer dial with the NOS and fuel bars](docs/speedometer-dial.png)

## New in this version

- Built on GIMZZY larp 4.5.1 (its source, `GimzzyLarp-v4.5.1.zip`), merged with the mods above. First start compiles every shader again (15 to 25 minutes on a fast PC).
- **First-person driving camera, by Stygia** ([fp-drivecam](https://github.com/reqlay/fp-drivecam), used with Stygia's permission; all the driving updates and fixes are Stygia's): in first person in a vehicle the camera moves with the car. Braking, acceleration, cornering, bumps, impacts and landings move the head, with look-ahead into turns, drift slip, a levelled or leaned horizon on bikes, quads and boats, and G-load and horizon stabilisation in planes and helicopters. Settings in `fp-drivecam.ini` next to `larp.exe`, made on first use and re-read while the game runs; `LARP_FP_DRIVECAM=0` leaves it out.
- **Manual 6 clutch (new):** in manual, hold **LB** to disengage the drive: the engine revs freely and no torque reaches the wheels. `LARP_MANUAL_CLUTCH=<button>` picks another button, `off` removes it. Manual 6 is jackonick's 2026-12-06 version; it also acts only while you sit in a vehicle now (shift taps were taken on foot beside a parked car).
- First person: the phone-call focus fix now also covers a call held out on speaker (the phone at 30 to 40 cm). Reading texts is left as the game has it.
- Lucia's makeup: the glossy plastic face and makeup replacing the skin with Everyday and Evening mirror makeup (LarpCity pull requests 3260 and 3261: compact pixel exports routed to the enabled colour targets, and bounded scalar table reads in the decoration blur). Not yet checked in the game.
- GIMZZY 4.5.1's own fixes: sun and local-light shadow masks translate exactly on 32-lane GPUs, SSR reflections on water, boats and glass no longer resolve in 4x4 squares, and more (see GIMZZY's `CHANGELOG.md`).

Not changed: in first person the camera is still limited in pitch on the phone, and at an ATM the camera stays in first person. The driving camera, the clutch, the speaker-phone focus and the makeup fixes have not been played yet.

Each mod has a flag, an environment variable of the process that starts `larp.exe`. All the mods are on by default; set the flag to turn one off.

| mod | on | off | default |
| --- | --- | --- | --- |
| First person (View's fourth step) | unset, or `LARP_FIRST_PERSON=1` | `LARP_FIRST_PERSON=0` | on |
| Speedometer | unset or `LARP_SPEEDOMETER=mph`; `kmh` for km/h | `LARP_SPEEDOMETER=off` | on, mph |
| Manual 6 gearbox (clutch: hold LB in manual) | unset: installed, starts automatic; B+X in game toggles manual; `LARP_MANUAL=1` starts in manual; `LARP_MANUAL_CLUTCH=<button>` moves the clutch | `LARP_MANUAL=0` (or `off`) removes the hook; `LARP_MANUAL_CLUTCH=off` removes only the clutch | on |
| First-person driving camera (by Stygia) | unset: on once in a vehicle in first person; tune in `fp-drivecam.ini` | `LARP_FP_DRIVECAM=0` | on |
| Mouse and keyboard (mouse look, WASD, key pictures for the prompts; controls in `KEYBOARD.txt`) | unset, or `LARP_KEYBOARD=1` | `LARP_KEYBOARD=0` | on |

Speedometer options: `LARP_SPEEDOMETER_SCALE=1.3` (size multiplier), `LARP_SPEEDOMETER_LAYOUT=dial|man6` (round dial, or the Manual 6 box), `LARP_SPEEDOMETER_DEMO=1` (show it on foot with made-up values).

Other flags: `LARP_VIEW_HEAP=uncapped` keeps the larger host view heap (the default is the portable 1,000,000 views, which the replacement shaders need on AMD); `LARP_UPSCALER` and `LARP_FRAME_GENERATOR` are the F10 options (the frame generator defaults to `off`).

## Protagonist Swap

`bin\winmm.dll` in the release zip is **Protagonist Swap** (Alpha 2.1) by **Sweet-Victory**, GPL-3.0-or-later ([source](https://github.com/Sweet-Victory/protagonist-swap-mod), built unmodified from commit `f7218a0`; details in `NOTICE-PROTAGONIST-SWAP.txt`). It lets Lucia or Jason play as another story character, with their look and optionally their own body and moves. It changes nothing until you pick someone in its menu (F5, or RB + D-pad Right on a pad). Delete `bin\winmm.dll` to leave it out. It is not part of this source tree, only of the release zip. `run-linux.sh` loads it under Wine when the file is there.

## Where the Windows release saves

Saves and settings: `%APPDATA%\GimzzyLarp\data` (usually `C:\Users\<you>\AppData\Roaming\GimzzyLarp\data`), the folder GIMZZY's package uses, so the two share them and the saves survive moving or deleting the release folder. A `data` folder beside `bin\` from v0.5.0 or earlier is copied there the first time, only if `%APPDATA%\GimzzyLarp\data` does not exist yet; it is left where it is. If it exists already (GIMZZY's package was run), copy `data\7952987A\saves` and `storage` over by hand. `configure.cmd` asks for the game's folder (type it, paste it, or drag the folder or the game's exe into the window) and then where the shader cache goes (it grows to several GB; this folder, or another drive). The choice is kept in `%APPDATA%\GimzzyLarp\cache-dir.txt`, as in GIMZZY's package, and `change-cache.cmd` asks again. Both come from GIMZZY's package. `logs\play.log` stays in the release folder.

## Files the release does not carry (Windows)

The DLSS, FSR and NVIDIA Streamline libraries (`bin\dlss`, `bin\fsr`, `bin\streamline`) are NVIDIA's and AMD's, under their own licences, and are not in the zip. Run `get-missing-files.cmd` from the unpacked release (it is in `windows/` here and at the top of the zip): it asks whether you play on an NVIDIA RTX card (DLSS, DLSS frame generation, Streamline: about 120 MB), on an AMD or other card (FSR: about 87 MB), or both, downloads those files into `bin\`, and checks every one against its SHA-256. It can be run again at any time; a file that is already there and right is kept. `get-missing-files.cmd -Only nvidia|amd|all` skips the question and `-From <GIMZZY package folder>` takes the files from a GIMZZY package you already have. The files come from the AvixWinner/larp-winner repository at a fixed commit, which holds GIMZZY's package files byte for byte; if it is ever gone, copy the three folders from a GIMZZY package by hand. Without them the game still starts; the DLSS and FSR options are just not available.

## Patched vkd3d-proton (Linux, AMD RADV)

On Linux the host D3D12 is vkd3d-proton. AMD cards on Mesa RADV need two patches to it, which `patches/` holds: `vkd3d-proton-wave32.patch` (caps `WaveLaneCountMax` to 32 when `VKD3D_FORCE_WAVE32=1`, so compute shaders are not dropped) and `dxil-spirv-typed-uav-coherence.patch` (marks typed UAV buffers coherent: without it the playable character's face is slack and twitchy on RADV). The prebuilt `d3d12.dll` and `d3d12core.dll` are in this repository in `linux/vkd3d-proton/` (and in the release zip), built from vkd3d-proton at `71cae091b065` (its `subprojects/dxil-spirv` at `b540c8a2484e`) with those two patches; vkd3d-proton is LGPL-2.1 (its `LICENSE` is beside the DLLs). `run-linux.sh` installs them for you. By hand: copy both DLLs next to `larp.exe` and start with `VKD3D_FORCE_WAVE32=1` and `VKD3D_CONFIG=dxr11,no_descriptor_heap`. Do not use them on Windows: there the system D3D12 is used.

## Building on Linux (cross-compile for Windows, run under Proton)

Needs Rust with the `x86_64-pc-windows-msvc` target, `clang-cl`, `lld-link`, `llvm-lib` and an MSVC plus Windows SDK sysroot. `build-linux.sh` does the build:

    MSVC_SDK=/path/to/sysroot ./build-linux.sh

The replacement shaders (`shaders/replace`) are compiled during the build with dxc (the DirectX Shader Compiler). `build-linux.sh` uses the one `DXC=/path/to/dxc` names, else one on the path, else downloads the pinned release into `deps/dxc` (checksum checked; `DXC_FETCH=0` downloads nothing). A plain `cargo build` fails with "dxc did not start: No such file or directory ... name the compiler in DXC" when there is none. If you cannot use dxc, unpack the release zip's `bin/shader-replace` into `target/shader-replace` first: the build then finds the compiled files newer than the sources and skips dxc.

The result is `target/x86_64-pc-windows-msvc/release/larp.exe`. Run it as described under Running on Linux below. The first start builds every host pipeline (about 10 minutes, with a cache of tens of GB); later starts take seconds. Keep the cache directory (`LARP_CACHE_DIR`) between runs.

Known: in first person the camera is limited in pitch while on the phone.

## Running on Linux

Download the release zip and this repository's `run-linux.sh` (or clone the repository), then run it:

    ./run-linux.sh

The first time it asks three questions and remembers the answers (in `~/.local/share/larp-villain/config`):

1. **The game's folder**: the one that holds `game_scarlett_master.exe` (the files you supply; none are included here). A path with spaces is fine, quotes are optional.
2. **The downloaded larp-villain**: the zip you downloaded, the unzipped folder, or its `larp.exe`. A zip is unpacked for you.

3. **A native `d3dcompiler_47.dll`**: a path to one, `download` to fetch Microsoft's from its Windows SDK package (you accept the licence first), or Enter to skip. See Ray tracing below; without one the lighting is degraded.

After that `./run-linux.sh` starts the game without asking. To change an answer, edit that `config` file or delete it, or give it once in the environment: `GAME_DIR=/other/game LARP_VILLAIN=/path/to/larp-villain.zip ./run-linux.sh`.

What it does: finds Proton (or `wine`), makes a Wine prefix on the first run, puts the DXVK `dxgi.dll` from your Proton next to `larp.exe` and installs the patched vkd3d-proton (from the release's `linux/vkd3d-proton`, else this repository's). Prefix, shader cache, saves and the log (`logs/play.log`) live in `~/.local/share/larp-villain` (`STATE_DIR` changes it). The first start builds every pipeline (about 10 minutes); keep the cache between runs.

Environment options: `PROTON_DIR` (Proton's `files` folder, if it is not found by itself), `CONSOLE=series-s`, `INTRO=1` (play the intro), `FRAME_RATE=30|40|60`, `FORK=0` (skip the patched vkd3d-proton; the playable character's face is then slack and twitchy on AMD). `./run-linux.sh 120` stops after 120 seconds. Any `LARP_*` variable of your shell reaches the program, so `LARP_FIRST_PERSON=0 ./run-linux.sh` turns first person off.

**Ray tracing needs a native `d3dcompiler_47.dll`.** Wine's own copy fails on some of the passes that set up host ray tracing, so without a native one ray tracing is off and the lighting is wrong. It is not shipped here: the Windows SDK licence is worded for programs that run on a Microsoft operating system, so whether it covers use under Wine is for you to judge. Three ways to get it:

- Answer `download` when `run-linux.sh` asks (or run `./get-d3dcompiler.sh` yourself). It downloads Microsoft's Windows SDK package (about 160 MB, from nuget.org, checksum checked) after you type "I accept" to its [licence](https://aka.ms/WinSDKLicenseURL), takes the 64-bit `d3dcompiler_47.dll` out of it and keeps it in `~/.local/share/larp-villain`. `D3DCOMPILER_ACCEPT_LICENSE=1` accepts without the question.
- Copy it from a Windows install (`C:\Windows\System32\D3DCompiler_47.dll`) or the Windows SDK (`bin/<version>/x64/d3dcompiler_47.dll`).
- Give any 64-bit copy with `D3DCOMPILER_47=/path/to/d3dcompiler_47.dll ./run-linux.sh`; it is copied next to `larp.exe`.

**A build from source:** the script accepts a `larp.exe` path, but it also needs `shader-replace`, `SDL3.dll` and the VC runtime DLLs beside it. The easy way is to unzip the release, replace its `bin/larp.exe` and `bin/shader-replace` with yours (`target/shader-replace` from your build), and give the script that folder. Or use larp-linux's `launch-linux.sh` (from the [larp-linux repository](https://radicle.network/nodes/iris.radicle.network/rad:z2tadPKSM3uTodtWFW6Fxwco7aksS)) with `GAME_DIR=... LARP_EXE=/path/to/larp.exe`; it clears every `LARP_*` variable, so the mods run with their defaults.

## From GIMZZY's larp build

Taken from GIMZZY's larp build (GPL-3.0-or-later, see `NOTICE-GIMZZY.txt`, which also carries GIMZZY's attribution term; this is a modified version): **TV and phone call audio** (the audio DSP's convolution is computed on the CPU; `LARP_DSP_CONVOLVE=0` turns it off, `LARP_DSP_GAIN` sets its level, default 2), the **water** tile-list fix (black blocks in the water reflection), **mouse and keyboard** play (ported there from Darner, GPL-3.0), and **NVIDIA Streamline frame generation** (F10 > Frame generator > `streamline`, then restart; RTX cards only, off by default, needs the `bin\streamline` folder of GIMZZY's package, which is not included; not tested here). The optional third-party MFG Unlocker (`bin\mfg\MFGUnlocker.dll`) is not included either. F2 frees the mouse pointer.

## Credits

- **First person** (View's fourth step, the apartment fix), the fix for blurry phone calls and the **speedometer**: this fork (Villain-GH).
- **First-person driving camera**, and all its updates and fixes: **Stygia** ([fp-drivecam](https://github.com/reqlay/fp-drivecam), MIT, v0.5.0: now with brake-to-stop suspension rebound, side-slope camber leveling and a wheelie side-peek scaled to the bike's chassis; its licence is kept in `crates/larp-loader/src/drivecam/LICENSE-fp-drivecam`), reimplemented here with Stygia's permission.
- **Manual 6 gearbox**, its clutch and the gear and RPM reading the speedometer shows: **jackonick** ([jackonick/Manual-6](https://github.com/jackonick/Manual-6)), GPL-3.0-or-later.
- **Protagonist Swap** (`bin\winmm.dll` in the release): **Sweet-Victory** ([protagonist-swap-mod](https://github.com/Sweet-Victory/protagonist-swap-mod)), GPL-3.0-or-later.
- The rest as below.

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
