![First person view](docs/first-person.jpg)

# larp-villain

The full larp build, built on **VODKA v0.5.1** by skuza (a GIMZZY-derived larp fork; source from [skuza-oss/vodka](https://github.com/skuza-oss/vodka) at `f57e5a4`), with first person, a first-person driving camera, per-camera gameplay FOV (`fov.ini`), a speedometer (round dial with NOS and fuel or charge bars), the Manual 6 gearbox with a clutch, mouse and keyboard play, Menyoo DX12 (a mod menu), Protagonist Swap, plus fixes for AMD cards. It is the exact tree that was built and played under Proton on AMD (RADV, RX 6900 XT) with the Wine host. Everything below the line is VODKA's README.

![The speedometer dial with the NOS and fuel bars](docs/speedometer-dial.png)

## Install on Windows

1. Extract the whole zip (right-click > Extract All) to a folder you own, as `C:\Games\Villain-FPS` (not Program Files, not inside the zip).
2. Double-click **`install.cmd`**. It asks for the game's folder (drag it into the window), downloads DLSS or FSR for the graphics card it finds, asks where the shader cache goes, and puts a shortcut on the desktop. It can be run again at any time and keeps what is already set. Coming from an earlier larp-villain or Villain-FPS folder: `install.cmd -From D:\old-folder` takes its game folder, `fov.ini`, `fp-drivecam.ini`, key bindings, DLSS/FSR files and shader cache.
3. Start with the desktop shortcut or `series-x.cmd`. The first start compiles shaders (15 to 25 minutes, once).

Turn mods on or off, and pick mph/km/h or the speedometer look, in **`options.ini`** (read at each start). `START-HERE.txt` in the zip has the same steps.

## New in this version (0.8.0)

- **Per-camera Gameplay FOV (`fov.ini`)**: independent 4-camera horizontal FOV (3P/1P on foot & in vehicles, `60`–`130` deg or `default`) beside `larp.exe`, reloading live in-game within 0.5 s without F10.
- **`fp-drivecam` upgraded to v0.5.2** (Stygia, `622aef9`): gear-shift head response, dynamic speed/accel/braking FOV (composes cleanly with `fov.ini`), fixed wheelie peek side, and fault-safe reads.
- **PengVIn companion mod (`Villain-FPS`)**: drop-in `villain_fps.so` for PengVIn (`mods/`) bringing Speedometer + Manual 6 + `fp-drivecam` v0.5.2 + live `villain_fps.ini` FOV to PengVIn.

### Carried over from 0.7.0

- **Built on VODKA v0.5.1** (skuza), merged with the mods above. From VODKA's changelog: much lower CPU cost a frame in the city (multi-threaded command lists, async compute, descriptor and heap fast paths), Intel XeSS 3.0.2 upscaling and frame generation, ultrawide built in (VI-Ultrawide by outcome, `LARP_ULTRAWIDE=1`), DualSense triggers and haptics, Draw Distance / Crowd / Traffic density options, an F9 performance overlay, white-cutscene and indoor sunlight fixes, and in 0.5.1 fixes for audio crackling and frame pacing. See `CHANGELOG.md` and `NOTICE-VODKA.txt`.
- The first start compiles the shaders again (15 to 25 minutes on a fast PC). Needs Direct3D 12 Agility SDK **1.620.2** (VODKA's): `bin\D3D12` carries it.
- **VODKA's own README says it supports NVIDIA RTX cards only.** This build was played on an AMD RX 6900 XT under Linux (Proton, the patched vkd3d-proton below) and runs well there; AMD on Windows is untested.
- VODKA's own launcher (`vodka-launcher.exe`) is not part of this release: start with `series-x.cmd` as before (Linux: `run-linux.sh`). The program is still `bin\larp.exe`.
- Upscaler setting: `xess` is 3 (VODKA's); `native` (the title's own upscaler at the full output size, no DLSS/FSR/XeSS) is 4. Frame generator: `off` is 4.
- VODKA's own first person (F7) is switched off while ours (View's fourth step) is in. Menyoo also uses F7.
- The mods are carried over and updated: first person, the first-person driving camera (Stygia, fp-drivecam v0.5.2), per-camera gameplay FOV (`fov.ini`), Manual 6 with clutch (jackonick), the speaker-phone focus, the makeup fixes, the speedometer, Menyoo DX12 3.6.1, Protagonist Swap 2.1.

Not changed: in first person the camera is still limited in pitch on the phone, and at an ATM the camera stays in first person.

Each mod has a flag, an environment variable of the process that starts `larp.exe`. All the mods are on by default; set the flag to turn one off. On Windows, `series-x.cmd` sets these from `options.ini` and ignores the ones of the shell it starts in: change `options.ini` instead.

| mod | on | off | default |
| --- | --- | --- | --- |
| First person (View's fourth step) | unset, or `LARP_FIRST_PERSON=1` | `LARP_FIRST_PERSON=0` | on |
| Speedometer | unset or `LARP_SPEEDOMETER=mph`; `kmh` for km/h | `LARP_SPEEDOMETER=off` | on, mph |
| Manual 6 gearbox (clutch: hold LB in manual) | unset: installed, starts automatic; B+X in game toggles manual; `LARP_MANUAL=1` starts in manual; `LARP_MANUAL_CLUTCH=<button>` moves the clutch | `LARP_MANUAL=0` (or `off`) removes the hook; `LARP_MANUAL_CLUTCH=off` removes only the clutch | on |
| First-person driving camera (by Stygia) | unset: on once in a vehicle in first person; tune in `fp-drivecam.ini` | `LARP_FP_DRIVECAM=0` | on |
| Gameplay camera FOV (4 cameras: 3P/1P on foot & in vehicles) | unset: hooks active; edit `fov.ini` beside `larp.exe` (reloads live within 0.5 s) | `LARP_FOV=0` (or `enabled = false` in `fov.ini`) | on (`default` = untouched) |
| Mouse and keyboard (VODKA's: raw mouse aim, per-vehicle controls, key-cap prompts; F10 > Controls remaps, `bindings.ini`) | unset, or `LARP_MNK=1` | `LARP_MNK=0` | on |

Speedometer options: `LARP_SPEEDOMETER_SCALE=1.3` (size multiplier), `LARP_SPEEDOMETER_LAYOUT=dial|man6` (round dial, or the Manual 6 box), `LARP_SPEEDOMETER_DEMO=1` (show it on foot with made-up values).

### Gameplay camera FOV (`fov.ini`)

No F10 menu needed: on first launch, `larp.exe` creates `fov.ini` beside itself (`bin\fov.ini` in a release zip). Edit any value in Notepad or any text editor and save — changes apply live in-game within 0.5 seconds.

- Four independent cameras: `third_person_foot`, `third_person_vehicle`, `first_person_foot`, `first_person_vehicle`.
- Values are **horizontal FOV in degrees at 16:9**: `default` (or `0`) leaves the game's own FOV untouched; `60` to `130` sets a custom hipfire FOV while aiming, scopes, sprint, and speed kicks scale proportionally.
- **Suggested values** (also listed inside `fov.ini`):
  - Game default: ~79° (third person on foot), ~84° (first person)
  - Comfortable: `85`–`95` (third person), `90`–`105` (first person)
  - Wide / PC feel: `95`–`105` (third person), `100`–`115` (first person)
  - Ultrawide / max: `110`–`130`
- Set `enabled = false` in `fov.ini` or `LARP_FOV=0` in the environment to disable all FOV overrides.

### PengVIn support (Villain-FPS drop-in `.so`)

If you play on **PengVIn** (native Linux Vulkan) instead of VODKA/LARP/GIMZZY, use the companion **Villain-FPS** drop-in mod (`villain_fps.so`): drop `villain_fps.so` into your PengVIn `mods/` folder. It brings the Speedometer (dial / `man6`), Manual 6 gearbox with clutch, `fp-drivecam` v0.5.2, and live-reloading 4-camera FOV (`villain_fps.ini`) to PengVIn while coexisting cleanly with PengVIn's built-in First Person and Pause Menu FOV.

Other flags: `LARP_UPSCALER` and `LARP_FRAME_GENERATOR` are the F10 options (the frame generator defaults to `off`).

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

VODKA carries material from GIMZZY's larp build (GPL-3.0-or-later, see `NOTICE-GIMZZY.txt`, which also carries GIMZZY's attribution term; this is a modified version): **TV and phone call audio** (the audio DSP's convolution is computed on the CPU; `LARP_DSP_CONVOLVE=0` turns it off, `LARP_DSP_GAIN` sets its level, default 2), the **water** tile-list fix (black blocks in the water reflection), **mouse and keyboard** play (ported there from Darner, GPL-3.0), and **NVIDIA Streamline frame generation** (F10 > Frame generator > `streamline`, then restart; RTX cards only, off by default, needs the `bin\streamline` folder of GIMZZY's package, which is not included; not tested here). The optional third-party MFG Unlocker (`bin\mfg\MFGUnlocker.dll`) is not included either. F2 frees the mouse pointer.

## Credits

- **First person** (View's fourth step, the apartment fix), the fix for blurry phone calls and the **speedometer**: this fork (Villain-GH).
- **First-person driving camera**, and all its updates and fixes: **Stygia** ([fp-drivecam](https://github.com/reqlay/fp-drivecam), MIT, v0.5.2: brake-to-stop suspension rebound, side-slope camber leveling, wheelie side-peek, gear-shift head response, and dynamic speed/accel/braking FOV; its licence is kept in `crates/larp-loader/src/drivecam/LICENSE-fp-drivecam`), reimplemented here with Stygia's permission.
- **Manual 6 gearbox**, its clutch and the gear and RPM reading the speedometer shows: **jackonick** ([jackonick/Manual-6](https://github.com/jackonick/Manual-6)), GPL-3.0-or-later.
- **Menyoo DX12** (`bin\dxgi.dll` and `bin\menyooStuff` in the release): **joeplenty** ([menyoo-dx12](https://github.com/joeplenty/menyoo-dx12)), MIT.
- **Protagonist Swap** (`bin\winmm.dll` in the release): **Sweet-Victory** ([protagonist-swap-mod](https://github.com/Sweet-Victory/protagonist-swap-mod)), GPL-3.0-or-later.
- **Base**: **VODKA** by **skuza** ([skuza-oss/vodka](https://github.com/skuza-oss/vodka), GPL-3.0-or-later), with material from **GIMZZY**'s larp build and **VIctory** (Marvisak). The rest as below.

---

# VODKA

**[💬 Join VODKA on Fluxer](https://fluxer.gg/KWtkSeP9)** · **[☕ Support on Ko-fi](https://ko-fi.com/skuza)**

VODKA (by **skuza**) is a high-performance standalone Windows x64 fork of `larp`, an Xbox Series compatibility layer. It runs the title from a copy you supply and focuses on pushing rendered frame rates, VRAM stability, and effortless PC setup.

**This repository and its release ZIP contain no original game files, game code, game assets, saves, caches, or proprietary SDK binaries.** Supply your own copy of the Xbox Series title. The project is independent of the game's developer and publisher. The layer uses replacement HLSL written by hand or adapted from the layer's own shader translation output. See `shaders/replace/README.md` in the source tree.

## Community & support

- Chat, help and news: [VODKA on Fluxer](https://fluxer.gg/KWtkSeP9)
- Support development: [Ko-fi](https://ko-fi.com/skuza)
- Mirror (code and releases, used by the launcher when GitHub is down): [git.gtahub.st/skuza/vodka](https://git.gtahub.st/skuza/vodka)

## Requirements

- **An NVIDIA GeForce RTX card.** VODKA is built and tested on NVIDIA only. AMD and Intel cards are not supported: AMD cards often crash in the driver's shader compiler. On AMD, use [LarpCity's AMD build](https://github.com/larpcity/larp/releases).
- Windows 10 or 11 x64 and an x86-64-v3 CPU with AVX2.
- A Direct3D 12 GPU and driver with Shader Model 6.6, Resource Binding Tier 3 for direct descriptor indexing, and support for 32-lane waves. Hardware ray tracing requires DXR. The benchmark below used an RTX 3070 and the Series S preset. Other GPUs, drivers, and the Series X preset may behave differently. [Direct3D 12 descriptor indexing requirements](https://microsoft.github.io/DirectX-Specs/d3d/HLSL_SM_6_6_DynamicResources.html#device-capability).
- Microsoft Direct3D 12 Agility SDK 1.620.2 beside the executable. The downloader also offers DLSS, FidelityFX, Streamline, and SDL3 for the features you use.

## Quick start

Download `vodka-win64.zip` and `SHA256SUMS.txt` from the same release. Compare the listed hash with the output of `Get-FileHash -Algorithm SHA256 .\vodka-win64.zip`, then extract the ZIP to a writable folder outside your game directory.

### GUI launcher

Keep `vodka-launcher.exe` beside `vodka.exe` and open it. Point it to your game folder, install the verified runtimes (including NVIDIA Streamline and built-in **MFG-Unlocker** for RTX 20/30/40 DLSS Frame Generation), customize your theme in **Settings → Game & Paths** (synced live to the in-game `F9` performance HUD, `F10` menu, and Compiling Pipelines banner via `LARP_OVERLAY_THEME`), remap controls in **Settings → Keybinds**, adjust your quick graphics settings on the Play screen, and hit **Play**. Settings auto-save directly to `settings.ini` and the launcher config, and the launcher automatically checks GitHub Releases for SHA-256-verified updates. The launcher uses Microsoft Edge WebView2.

### Command line

Open PowerShell in the extracted folder. This example downloads the Direct3D runtime, DLSS, Streamline, MFG-Unlocker (for RTX 20/30/40 DLSS Frame Generation), FidelityFX, and SDL3. Use `-Components D3D12` for the Direct3D runtime alone. The downloader verifies pinned SHA-256 digests and saves upstream license terms beside them.

```powershell
.\scripts\get-runtimes.ps1 -Components D3D12,DLSS,Streamline,MFG,FSR,SDL3
$env:LARP_DLSS_PATH = Join-Path $PWD.Path 'dlss'
$env:LARP_STREAMLINE_DIR = Join-Path $PWD.Path 'streamline'
$env:LARP_MFG_UNLOCKER = Join-Path $PWD.Path 'mfg\MFGUnlocker.dll'
$env:LARP_FSR_PATH = Join-Path $PWD.Path 'fsr'
$env:LARP_RESOLUTION = '1920x1080'
$env:LARP_FRAME_RATE = '60'
.\vodka.exe run 'F:\Games\Xbox Series Title\game_scarlett_master.exe' --execute --console series-s
```

Run `.\vodka.exe config` to see the active data and cache paths. On Windows they default to `%LOCALAPPDATA%\larp\data` and `%LOCALAPPDATA%\larp\cache`. Set `LARP_DATA_DIR` and `LARP_CACHE_DIR` to use other locations outside the source checkout.

### Native DLSS Frame Generation on RTX 20/30/40/50 (Built-in MFG-Unlocker)

On NVIDIA RTX GPUs (including RTX 20/30/40 series), the launcher integrates [Universal MFG-Unlocker v1.7.3](https://github.com/dashdogy/MFG-Unlocker) directly alongside NVIDIA Streamline so you get **native DLSS Frame Generation (2×–4×) + NVIDIA Reflex** with much higher visual quality than FSR Frame Generation:

```ini
upscaler = dlss
upscaler_mode = quality
frame_generator = dlss
frame_generation = 2x
reflex = on
```

`upscaler_mode` takes `native` (DLAA: full resolution, Series X only), `ultra quality`, `quality`, `balanced`, `performance` or `ultra performance`.

FSR is also available for both upscaler and frame generator (`frame_generator = fsr`, `frame_generation = 2x`). The benchmark figures below count native rendered frames with frame generation disabled.

### PC Setup

The launcher's **PC Setup** page (opened once on first start) checks the usual causes of crashes and low frame rates: pagefile, NVIDIA shader cache profile, which GPU runs `vodka.exe` on PCs with two GPUs, hardware-accelerated GPU scheduling, driver version, game files, controller remappers, overlays, RAM and disk space, plus settings for your card's VRAM. **Apply all recommended** fixes them in one go (pagefile and GPU scheduling ask for administrator approval and a restart). Coming from LarpCity? The same page finds your LarpCity saves and imports them, backing up VODKA's own saves first.

### Mods

`.dll` and `.asi` mods in a `mods` folder beside `vodka.exe` load before the game starts (ported from LarpCity). `.asi` files beside ViceHook (`vicehook.dll`) are left to it. `LARP_MODS_DIR` adds another folder, `LARP_NO_MODS=1` turns loading off. Mods run with full access to your PC: only use ones you trust.

### Ultrawide (built-in VI-Ultrawide)

Turn on **Ultrawide** in the launcher's Graphics page (or set `LARP_ULTRAWIDE=1`) to play at your monitor's own resolution: 21:9, 32:9 or any other shape, with the HUD and menus laid out for it and the loading art fitted. It is [VI-Ultrawide](https://github.com/outcome/VI-Ultrawide) by **outcome**, built into `vodka.exe` (no `dxgi.dll` needed). Its options (a fixed `res_x`/`res_y` instead of the monitor's, `fov_scale`, `hud_scale`, `disable_upscaling`, ...) are in `ultrawide\uw-options.ini` beside `vodka.exe`, created on the first start with it on. Off by default; 16:9 players need nothing.

### Native PC Keyboard & Mouse Controls

VODKA ships with native 1:1 raw mouse aiming, context-aware per-seat driving/boat/aircraft controls, surgical native RAGE actions (`H` headlights, `G` quick throw/detonate, `X` swap camera shoulder, `Ctrl` underwater dive, `RMB` drive-by aim without braking, scroll-wheel weapon switching, 0 ms minigame right-stick detection), PC keyboard key-cap / PlayStation button prompts, and a live in-game **`F10 → Controls`** editor (ported from `CNF-Mouse-Keyboard`, `Night6767/NativeKeyboardandMouse`, `Darner`, and `larpcity/larp`, GPL-3.0-or-later).

> **In-game preset:** Set GTA VI's in-game controller scheme (**Pause → Settings → Controls**) to **`Classic`** (the game's stock default on fresh saves) so `Shift` = Sprint, `Ctrl` = Crouch, `Space` = Jump/Handbrake, `R` = Reload, `Q` = Cover, and PC key-cap prompts match out of the box.

- **Live hotkeys:** `F5` Force On-Foot toggle · `F6` cursor lock/unlock · `F7` First-Person View · `F8` cycle vehicle camera auto-center (`auto` 1.5 s / `off` / `on`) · `[` / `]` live AimSensitivity · `F9` performance HUD · `F10` settings & live Controls · `Alt+Enter` borderless fullscreen toggle.

### Post-Processing & Screen Effects

In **Settings → Graphics → Post-Processing & Screen Effects** (also in `settings.ini` and the in-game `F10` menu), you can toggle:

- **Motion Blur** (`motion_blur`) — camera and object motion blur.
- **Depth of Field** (`depth_of_field` / `LARP_DEPTH_OF_FIELD=0`) — *experimental*; disables depth-of-field blur so everything stays in focus.
- **Vignette** (`vignette` / `LARP_VIGNETTE=0`) — *experimental*; disables final-pass corner darkening (re-translates only the ~13 composite shaders on next launch).
- **Aim & Speed Vignette** (`aim_vignette` / `LARP_AIM_VIGNETTE=0`) — *experimental, build 1.0.2.1*; disables the extra dark vignette and exposure shift while aiming or driving fast.
- **Dark Screen Edges** (`dark_edges` / `LARP_DARK_EDGES=0`) — *experimental, partial*; disables the dark top/bottom/side screen gradients in both the composite and local-exposure grid.
- **Heat Haze** (`heat_haze` / `LARP_HEAT_HAZE=0`) — *experimental*; takes the built-in zero-heat-haze skip path in `PS_EarlyComposite_HeatHaze_*` and `CS_*ApplyDiffusionInScattering_HeatHaze`, removing heat shimmer distortion while keeping sky and atmospheric scattering intact.

All five shader/hook toggles default to **On** (leaving the title's look and full shader cache untouched until toggled off).

## Performance

Measured on an **RTX 3070 8 GB** + **Ryzen 5 7600 (6C/12T)**, Xbox Series S preset, **1920×1080**, **DLSS Quality (Preset K)**, **Hardware Ray Tracing ON**, **Native / Frame Generation OFF**, 8 subrender workers, warm caches:

### VODKA v0.4.0 vs LarpCity `v1.2.6-rc.2` (Back-to-Back Warm Runs, `-NoCardTimes`)

| Benchmark | **VODKA v0.4.0** | LarpCity `v1.2.6-rc.2` (`06c7b857`) | Gain |
| --- | ---: | ---: | ---: |
| **City — Median (120 s open world)** | **`30.4 fps`** (`33.0 ms`) | `25.4 fps` (`39.4 ms`) | **+19.7%** (`+5.0 fps` / `-6.4 ms`) |
| **City — Matched Draws (`8.4k–9.1k`)** | **`29.8 fps`** | `26.0 fps` | **+14.6%** (`+3.8 fps`) |
| **City — 1% Low (p99 frametime)** | **`23.4 fps`** (`42.8 ms`) | `20.4 fps` (`49.1 ms`) | **+14.7%** (`+3.0 fps`) |
| **City — CPU Frame Prep** | **`3.9 ms`** | `6.3 ms` | **-38.1%** (`-2.4 ms`) |
| **Prologue — Median (best of 2 `rc.2`)** | **`47.0 fps`** | `43.2 fps` | **+8.8%** (`+3.8 fps`) |
| **Prologue — 1% Low (p99 frametime)** | **`36.2 fps`** | `33.0 fps` | **+9.7%** (`+3.2 fps`) |
| **Prologue — Peak VRAM** | **`6,122 MB`** | `6,414 MB` | **-292 MB** |

### Deterministic Prologue Cutscene (Historical Progression, `-NoCardTimes`)

| Metric / Draw Band | Original `cnf` v2 (`ce75e9b`) | **VODKA v0.2.2** | **VODKA v0.3.0 (Fat LTO + PGO)** | Gain vs `cnf` v2 |
| --- | --- | --- | --- | --- |
| **Overall Median FPS** | `40.20 fps` (`25.60 ms`) | `49.70 fps` (`20.10 ms`) | **`49.70 fps`** (`20.10 ms`) | **+23.6%** (`-5.50 ms`) |
| **Overall Mean FPS** | `36.34 fps` | `45.59 fps` | **`47.11 fps`** | **+29.6%** |
| **500–2000 draws** (interior / close-ups) | `43.80 fps` (`23.90 ms`) | `52.50 fps` (`19.10 ms`) | **`55.20 fps`** (`18.10 ms`) | **+26.0%** (`-5.80 ms`) |
| **3000–4500 draws** (heavy outdoor / water) | `27.60 fps` (`36.20 ms`) | `35.90 fps` (`27.80 ms`) | **`38.60 fps`** | **+39.9%** |
| **4500–7000 draws** (peak complexity) | `31.50 fps` (`31.70 ms`) | `35.90 fps` (`27.80 ms`) | **`36.90 fps`** | **+17.1%** |
| **Time to World Entry** | `60.5 s` | `52.4 s` | **`42.4 s`** | **-29.9%** (`-18.1 s`) |
| **Peak VRAM** | `7511 MB` | `7428 MB` | **`6415 MB`** | **-1096 MB** |

### Apples-to-Apples Same-Path `v0.2.2` → `v0.3.0` Progression (`LARP_CARD_TIMES=1`, `-Fast`)

| Build (same binary path & warm cache) | Overall Median | Mean | 1% Low | CPU Prep Median | `500–2000` draws | `3000–4500` draws |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| **VODKA v0.2.2** baseline | `38.70 fps` (`26.00 ms`) | `39.67 fps` | `25.40 fps` | `6.20 ms` | `49.50 fps` (`22.00 ms`) | `30.20 fps` |
| **VODKA v0.3.0 (Fat LTO + PGO)** | **`50.00 fps`** (`20.00 ms`) | **`47.14 fps`** | **`33.40 fps`** | **`3.00 ms`** | **`55.70 fps`** (`18.40 ms`) | **`37.60 fps`** |
| **Net `v0.3.0` Gain vs `v0.2.2`** | **+11.30 FPS (+29.2%)** | **+7.47 FPS** | **+8.00 FPS (+31.5%)** | **-3.20 ms (>2×)** | **+6.20 FPS (-3.60 ms)** | **+7.40 FPS (+24.5%)** |

### Open-World City Stress Test (`v0.3.0`, 15 s warmup + 120 s measurement, `-NoCardTimes`, 7000+ draws)

- **Overall:** **`33.00 fps` median** (`30.30 ms`), **`32.96 fps` mean**, **`48.4 s` world entry**, **`5867 MB` peak VRAM** (with NVIDIA DXCache trimmer reclaiming up to **~3.0 GB** of system RAM working set and `sendprep` gaining up to **1.29 ms/frame** of CPU/GPU overlap).
- **By draw band:** `3000–4500`: **`37.70 fps`** · `4500–7000`: **`33.10 fps`** · `7000+`: **`32.00 fps`** (`31.30 ms`).

In addition to Sprints 1–8 (which cut D3D12 command-list submissions from **152.5 to 78 lists/frame** and stripped >28,000 static DXIL instructions while keeping bit-exact unfused `SV_Position` invariance), `v0.3.0` adds Fat LTO + Prologue/City PGO (`x86-64-v3`), `RaytraceVBuffer` release-counter removal & `RAY_FLAG_SKIP_PROCEDURAL_PRIMITIVES` across 81 compute RT shaders, VRAM `LiveSlab` + `PREFER_FAST_TRACE` DXR acceleration, lock-free descriptor & region hot paths, 8 GB VRAM size-segregated heaps + `ownedslab` + `placeline`, split `sendprep` submissions, the complete **Gimzzy v3.0.0** audio-crackling and RAM/VRAM leak fix pack, and `larp-shader` exact mesh output counts & native f16/interp fixes. See the [changelog](CHANGELOG.md) for full details.

### Offline shader prewarming

To pre-translate shaders into the active `LARP_CACHE_DIR\shaders` cache before launching (also integrated into the GUI launcher):

```powershell
.\vodka.exe prepare-shaders 'F:\Games\Xbox Series Title' --pipelines
```

## Build from source

Install Rust via rustup, Visual Studio Build Tools with the C++ x64 workload and Windows SDK, and an x64 DirectX Shader Compiler. This checkout specifies its Rust toolchain in `rust-toolchain.toml`. The packaging script looks for DXC in `DXC`, the Windows Kits, the Vulkan SDK under `C:\VulkanSDK`, and PATH, in that order. Set `DXC` explicitly if you need a specific compiler version.

```powershell
.\scripts\build-release.ps1
```

The script builds `vodka.exe` with `-C target-cpu=x86-64-v3`, compiles the replacement shaders through Cargo, and writes `dist\vodka-win64`, its ZIP, and `dist\SHA256SUMS.txt`. Use `-TargetDir` to choose the Cargo output location or `-SkipBuild` to repackage an existing compatible release build. To run a source build, extract the resulting ZIP outside the checkout and follow the quick start.

For a launcher build, install Node.js, pnpm, and WebView2. In `launcher\`, run `pnpm install` and `pnpm tauri build`. The packager bundles the launcher as `vodka-launcher.exe` when available.

## License and credits

VODKA is licensed under **GPL-3.0-or-later**. Third-party source retains its upstream notices. Publish each binary release alongside equivalent access to the complete corresponding source for that exact build at no additional charge, including its build scripts, shader sources, and launcher sources when applicable. See [LICENSE](LICENSE) and [GPLv3 section 6](https://www.gnu.org/licenses/gpl-3.0.html#section6).

- **VIctory**, by Marvisak and contributors, provides the original Xbox Series compatibility layer. [VIctory](https://github.com/Marvisak/VIctory).
- **XCL**, by ivall and contributors, served as a reference for title behavior. The resulting fixes were written in VIctory's code. [XCL](https://github.com/ivall/xcl).
- **Darner**, by TrustNo1 and contributors, provided mouse and keyboard bindings, 1:1 mouse look, map and menu hooks, and post-processing shader/hook strips (`depth_of_field`, `vignette`, `aim_vignette`, `dark_edges`, originally by way of VIda and ZiZc3's VI-Patch) ported from `v2026.12.04.01`. Darner also provided the benchmark baseline. [Darner](https://git.gtahub.st/TrustNo1/Darner).
- **larp (CNF build)** and its contributors provided the direct source base for this fork. [CNF-larp-GTA-6](https://github.com/roystonfernz21/CNF-larp-GTA-6).
- **Community Enhanced larp** (`gamingwithhomie/larp`) and its contributors provided several ported correctness, stability, performance, and screen-effect toggles (save recovery, indirect-record validation, BC7 dictionary decoding, GPU buffer sync/readback, `Wait32BitValueX` mask, Chapter 1 hang fix, upload deduplication, VRAM/RT/query optimizations, and PR #591 screen-effect wiring). [gamingwithhomie/larp](https://github.com/gamingwithhomie/larp).
- **VI-Ultrawide**, by outcome, provides ultrawide and any-resolution support with a scaled HUD (v0.1.9, built in as `crates/larp-ultrawide`). [outcome/VI-Ultrawide](https://github.com/outcome/VI-Ultrawide).
- **Universal MFG-Unlocker** (`dashdogy/MFG-Unlocker`), downloaded on demand with pinned SHA-256 verification by the launcher and `scripts/get-runtimes.ps1`, unlocks native Streamline DLSS Frame Generation on RTX 20/30/40 GPUs. [dashdogy/MFG-Unlocker](https://github.com/dashdogy/MFG-Unlocker).
- **OceanDrive**, by SpaYco and contributors (GPL-3.0), provided async depth-tested geometry / depth-only / shadow / quad-mask PSO compilation, slow PSO stall diagnostics, Series S native TAAU upscaler fallback, and automatic NVIDIA shader-heap profile setup. [OceanDrive](https://oceanport.site/SpaYco/OceanDrive).
- **Upstream `larpcity/larp`** contributors (GPL-3.0-or-later) provided dozens of ported CPU/GPU/DXR/shader/correctness improvements integrated across `v0.3.0`–`v0.4.0` (including `#930`, `#1017`, `#1092`, `#1127`, `#1140`, `#1400`, `#1403`, `#1418`, `#1432`, `#1436`, `#1437`, `#1444`, `#1447`, `#1459`, `#1465`, `#1477`, `#1526`, `#1549`, `#1585`, `#1640`, `#1679`, `#1684`, `#1700`, `#1712`, `#1713`, `#1716`, `#1717`, `#1719`, `#1735`, `#1755`, `#1769`, `#1774`, `#1818`, `#1820`, `#1837`, `#1860`, `#1864`, `#1874`, `#1965`, `#2458`, `#3096`, `#3121`, `#3145`, `#3251`, `#3531`). [larpcity/larp](https://github.com/larpcity/larp).
- **GIMZZY** (`GimzzyLarpSrcV3.0.0`, GPL-3.0-or-later) provided the audio crackling fix suite (MMCSS `"Pro Audio"` + `THREAD_PRIORITY_TIME_CRITICAL`, x86_64 MXCSR FTZ+DAZ denormal flushing, 60 ms XMA decoded-ahead lead buffer, pooled XMA/Opus buffers, non-blocking refill, 50 ms dry-hold), RAM/VRAM leak & settle-hitch cures (`drivercache` NVIDIA DXCache working-set trimmer, `sweepfree`, `cardwait`, placed-view shape ring & descriptor normalization), GPU overlap/RT improvements (`sendprep`, `placeline`, `cullfirst`, `LARP_RT_FAST_TRACE`), and `larp-shader` passes (`meshexact`, `interphigh`, `f16native`).
- **DropItLikeItsHot** (`RicerBoy/DropItLikeItsHot`, GPL-3.0-or-later), **MiniXS** (`Androtim/MiniXS`, GPL-3.0-or-later), and **Boxon** (`CaullenOmdahl/Boxon`, GPL-3.0-or-later) provided `LARP_FILLED_LEVELS` (`#764`), the `descriptor::remake` / `with_host_or_pending` fixes (`#469`/`#471`), 64-way address-striped `watch.rs` + 4 KiB dirty tracking + 2 MiB `cold_skip` + hybrid `frame.rs` spin-sleep + dynamic MMCSS `"Games"` worker boost (`MiniXS #482`).
