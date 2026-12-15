//! Per-camera gameplay field of view (`fov.ini` beside `larp.exe`, live-reloaded in-game).
//!
//! Hooks the three modular gameplay camera finalize vtable slots in GTA VI build 1.0.2.1:
//!
//! | class vtable | slot | finalize    | camera                                                 |
//! |--------------|------|-------------|--------------------------------------------------------|
//! | +0x65b5f10   | 25   | +0x420c260  | first-person modular camera                            |
//! | +0x65b60b0   | 32   | +0x0fbcc20  | modular third-person camera                            |
//! | +0x63d96d0   | 32   | +0x3222d50  | derived third-person camera                            |
//!
//! Each wrapper calls the title's original finalize routine (preserving `fp-drivecam`'s
//! internal call hook inside `+0x420c260`), then remaps the stored vertical FOV at
//! `cam + 0x70` in `tan(vfov / 2)` space so hipfire lands exactly on the configured
//! horizontal FOV at 16:9 while aiming, scopes, sprint, and speed kicks scale
//! proportionally. Setting a row to `default` (or `0`) leaves the title's FOV untouched.
//!
//! `LARP_FOV=0` (or `off`) disables the hook before the title runs.

use std::fs;
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicBool, AtomicU32, AtomicUsize, Ordering};
use std::sync::{LazyLock, Mutex};
use std::time::{Duration, Instant, SystemTime};

/// Offset of vertical FOV (degrees, f32) on every modular gameplay camera.
const VFOV_AT: usize = 0x70;
/// First-person camera: FOV multiplier (~1.0 unzoomed) and horizontal zoom scale (~1.0 unzoomed).
const FP_FOV_MULT_AT: usize = 0x4464;
const FP_ZOOM_X_AT: usize = 0x1B20;
/// Clamping range matching the title's camera clamp.
const MIN_VFOV: f32 = 1.0;
const MAX_VFOV: f32 = 130.0;
/// Valid vertical FOV range for hipfire baseline detection.
const HIP_MIN: f32 = 35.0;
const HIP_MAX: f32 = 95.0;
/// Measured on-foot third-person hipfire vertical FOV in build 1.0.2.1 (~78.7 deg H at 16:9).
pub const THIRD_FOOT_STOCK_VFOV: f32 = 49.55;

/// Configurable horizontal FOV range (degrees at 16:9); `0.0` means game default.
pub const MIN_DEG: f32 = 60.0;
pub const MAX_DEG: f32 = 130.0;

/// What the patch came to.
#[derive(Debug, PartialEq, Eq)]
pub enum Hooked {
    Done(usize),
    Differs,
}

/// The four gameplay camera FOV slots.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Cam {
    ThirdFoot = 0,
    ThirdVehicle = 1,
    FirstFoot = 2,
    FirstVehicle = 3,
}

impl Cam {
    pub const ALL: [Cam; 4] = [
        Cam::ThirdFoot,
        Cam::ThirdVehicle,
        Cam::FirstFoot,
        Cam::FirstVehicle,
    ];

    pub fn key(self) -> &'static str {
        match self {
            Cam::ThirdFoot => "third_person_foot",
            Cam::ThirdVehicle => "third_person_vehicle",
            Cam::FirstFoot => "first_person_foot",
            Cam::FirstVehicle => "first_person_vehicle",
        }
    }

    fn short(self) -> &'static str {
        match self {
            Cam::ThirdFoot => "3p-foot",
            Cam::ThirdVehicle => "3p-vehicle",
            Cam::FirstFoot => "1p-foot",
            Cam::FirstVehicle => "1p-vehicle",
        }
    }
}

/// Parsed `fov.ini` settings. Values are horizontal degrees at 16:9 (`0.0` = game default).
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct FovConfig {
    pub enabled: bool,
    pub third_person_foot: f32,
    pub third_person_vehicle: f32,
    pub first_person_foot: f32,
    pub first_person_vehicle: f32,
}

impl Default for FovConfig {
    fn default() -> Self {
        Self {
            enabled: true,
            third_person_foot: 0.0,
            third_person_vehicle: 0.0,
            first_person_foot: 0.0,
            first_person_vehicle: 0.0,
        }
    }
}

impl FovConfig {
    pub fn get(self, cam: Cam) -> f32 {
        match cam {
            Cam::ThirdFoot => self.third_person_foot,
            Cam::ThirdVehicle => self.third_person_vehicle,
            Cam::FirstFoot => self.first_person_foot,
            Cam::FirstVehicle => self.first_person_vehicle,
        }
    }

    pub fn default_ini() -> &'static str {
        concat!(
            "# Gameplay camera FOV configuration (edits reload live in-game within 0.5 s)\n",
            "#\n",
            "# Values are horizontal FOV in degrees at 16:9:\n",
            "#   default (or 0) = leave the game's own FOV untouched\n",
            "#   60 to 130      = custom horizontal FOV in degrees (aiming, scopes, and sprint scale proportionally)\n",
            "#\n",
            "# Suggested values:\n",
            "#   Game default:    ~79 (third person on foot), ~84 (first person)\n",
            "#   Comfortable:     85 - 95  (third person),  90 - 105 (first person)\n",
            "#   Wide / PC feel:  95 - 105 (third person), 100 - 115 (first person)\n",
            "#   Ultrawide / max: 110 - 130\n",
            "#\n",
            "# Set enabled = false (or env LARP_FOV=0) to disable all FOV overrides.\n",
            "enabled = true\n",
            "\n",
            "# Third-person camera FOV (horizontal degrees at 16:9, or default)\n",
            "third_person_foot = default\n",
            "third_person_vehicle = default\n",
            "\n",
            "# First-person camera FOV (horizontal degrees at 16:9, or default)\n",
            "first_person_foot = default\n",
            "first_person_vehicle = default\n",
        )
    }

    pub fn parse(text: &str) -> Self {
        let mut cfg = Self::default();
        for raw in text.lines() {
            let Some((key, val)) = ini_key_val(raw) else {
                continue;
            };
            match key.to_ascii_lowercase().as_str() {
                "enabled" => {
                    if let Some(b) = parse_bool(val) {
                        cfg.enabled = b;
                    }
                }
                "third_person_foot" | "fov_third_person_foot" => {
                    if let Some(v) = parse_fov_value(val) {
                        cfg.third_person_foot = v;
                    }
                }
                "third_person_vehicle" | "fov_third_person_vehicle" => {
                    if let Some(v) = parse_fov_value(val) {
                        cfg.third_person_vehicle = v;
                    }
                }
                "first_person_foot" | "fov_first_person_foot" => {
                    if let Some(v) = parse_fov_value(val) {
                        cfg.first_person_foot = v;
                    }
                }
                "first_person_vehicle" | "fov_first_person_vehicle" => {
                    if let Some(v) = parse_fov_value(val) {
                        cfg.first_person_vehicle = v;
                    }
                }
                _ => {}
            }
        }
        cfg
    }

    fn summary(self) -> String {
        if !self.enabled {
            return "disabled".to_owned();
        }
        Cam::ALL
            .iter()
            .map(|&c| {
                let d = self.get(c);
                if d <= 0.0 {
                    format!("{}=default", c.short())
                } else if (d - d.round()).abs() < 0.05 {
                    format!("{}={:.0}", c.short(), d.round())
                } else {
                    format!("{}={d:.1}", c.short())
                }
            })
            .collect::<Vec<_>>()
            .join(" ")
    }
}

fn ini_key_val(raw: &str) -> Option<(&str, &str)> {
    let line = raw
        .trim_start_matches('\u{feff}')
        .split(['#', ';'])
        .next()?
        .trim();
    let (k, v) = line.split_once('=')?;
    let key = k.trim();
    (!key.is_empty()).then_some((key, v.trim()))
}

fn parse_bool(v: &str) -> Option<bool> {
    match v.trim().to_ascii_lowercase().as_str() {
        "1" | "true" | "yes" | "on" => Some(true),
        "0" | "false" | "no" | "off" => Some(false),
        _ => None,
    }
}

fn parse_fov_value(raw: &str) -> Option<f32> {
    let s = raw.trim().to_ascii_lowercase();
    if matches!(s.as_str(), "default" | "game" | "off" | "none") {
        return Some(0.0);
    }
    let cleaned = s
        .trim_end_matches("degrees")
        .trim_end_matches("deg")
        .trim_end_matches('\u{b0}')
        .trim();
    let n: f32 = cleaned.parse().ok()?;
    if !n.is_finite() || n < 0.0 {
        return None;
    }
    if n == 0.0 {
        Some(0.0)
    } else {
        Some(n.clamp(MIN_DEG, MAX_DEG))
    }
}

struct ConfigWatcher {
    path: PathBuf,
    stamp: Option<(SystemTime, u64)>,
    current: FovConfig,
}

impl ConfigWatcher {
    fn new(path: PathBuf) -> Self {
        if !path.exists() {
            let _ = fs::write(&path, FovConfig::default_ini());
        }
        let mut w = Self {
            path,
            stamp: None,
            current: FovConfig::default(),
        };
        w.reload_if_changed(true);
        w
    }

    fn reload_if_changed(&mut self, force: bool) -> bool {
        let Ok(meta) = fs::metadata(&self.path) else {
            return false;
        };
        let Ok(mtime) = meta.modified() else {
            return false;
        };
        let stamp = (mtime, meta.len());
        if !force && self.stamp == Some(stamp) {
            return false;
        }
        if let Ok(text) = fs::read_to_string(&self.path) {
            let parsed = FovConfig::parse(&text);
            let changed = force || parsed != self.current;
            self.current = parsed;
            self.stamp = Some(stamp);
            return changed;
        }
        false
    }
}

// ---- Pure FOV math & baseline tracking ----

/// Vertical FOV for a horizontal FOV at 16:9 (both in degrees).
pub fn hfov_to_vfov(hfov: f32) -> f32 {
    ((hfov * 0.5).to_radians().tan() * (9.0 / 16.0))
        .atan()
        .to_degrees()
        * 2.0
}

/// Horizontal FOV at 16:9 for a vertical FOV (both in degrees).
pub fn vfov_to_hfov(vfov: f32) -> f32 {
    ((vfov * 0.5).to_radians().tan() * (16.0 / 9.0))
        .atan()
        .to_degrees()
        * 2.0
}

fn tan_half(v: f32) -> f32 {
    (v * 0.5).to_radians().tan()
}

/// Computes the remapped vertical FOV for a camera whose title vertical FOV is `vfov`,
/// hipfire baseline is `hip`, and configured horizontal FOV at 16:9 is `target_deg`.
/// Returns `None` when `target_deg <= 0.0` (game default) or `vfov` is out of range.
pub fn remap(vfov: f32, hip: f32, target_deg: f32) -> Option<f32> {
    if !target_deg.is_finite()
        || target_deg <= 0.0
        || !vfov.is_finite()
        || !(MIN_VFOV..=MAX_VFOV).contains(&vfov)
    {
        return None;
    }
    let hip = if hip.is_finite() && (MIN_VFOV..=MAX_VFOV).contains(&hip) {
        hip
    } else {
        vfov
    };
    let target = hfov_to_vfov(target_deg.clamp(MIN_DEG, MAX_DEG));
    let ratio = (tan_half(vfov) / tan_half(hip).max(1e-4)).clamp(1.0 / 16.0, 2.0);
    Some(((tan_half(target) * ratio).atan().to_degrees() * 2.0).clamp(MIN_VFOV, MAX_VFOV))
}

/// Routes a finalize routine index (0 = first person, 1..=2 = third person) + vehicle state to its row.
pub fn route(routine: usize, in_vehicle: bool) -> Cam {
    match (routine == 0, in_vehicle) {
        (true, false) => Cam::FirstFoot,
        (true, true) => Cam::FirstVehicle,
        (false, false) => Cam::ThirdFoot,
        (false, true) => Cam::ThirdVehicle,
    }
}

/// Whether a first-person frame is unzoomed hipfire.
pub fn first_person_unzoomed(mult: f32, zoom: f32, vfov: f32) -> bool {
    mult.is_finite()
        && (mult - 1.0).abs() < 0.03
        && (!zoom.is_finite() || zoom >= 0.96)
        && vfov >= HIP_MIN
}

/// Tracks the hipfire baseline for third-person cameras by recording the vertical FOV
/// plateau held longest for at least 1 second within `HIP_MIN..=HIP_MAX`.
#[derive(Debug, Clone, Copy)]
pub struct Dwell {
    seed: Option<f32>,
    run_v: f32,
    run_since: f64,
    last: f64,
    seen: [(f32, f32); 4],
}

impl Dwell {
    const SETTLE: f64 = 1.0;
    const STILL: f32 = 0.05;
    const SAME: f32 = 0.25;
    const CAP: f32 = 120.0;

    pub const fn new(seed: Option<f32>) -> Self {
        Self {
            seed,
            run_v: f32::NAN,
            run_since: 0.0,
            last: 0.0,
            seen: [(0.0, 0.0); 4],
        }
    }

    pub fn observe(&mut self, v: f32, now: f64) {
        let dt = (now - self.last).clamp(0.0, 0.25) as f32;
        self.last = now;
        if !v.is_finite() || (v - self.run_v).abs() > Self::STILL || self.run_v.is_nan() {
            self.run_v = v;
            self.run_since = now;
            return;
        }
        if now - self.run_since < Self::SETTLE || !(HIP_MIN..=HIP_MAX).contains(&v) {
            return;
        }
        if let Some(slot) = self
            .seen
            .iter_mut()
            .find(|s| s.1 > 0.0 && (s.0 - v).abs() < Self::SAME)
        {
            slot.0 = v;
            slot.1 = (slot.1 + dt).min(Self::CAP);
        } else if let Some(slot) = self
            .seen
            .iter_mut()
            .min_by(|a, b| a.1.partial_cmp(&b.1).unwrap_or(std::cmp::Ordering::Equal))
        {
            *slot = (v, dt);
        }
    }

    pub fn hip(&self) -> Option<f32> {
        self.seen
            .iter()
            .filter(|s| s.1 >= Self::SETTLE as f32)
            .max_by(|a, b| a.1.partial_cmp(&b.1).unwrap_or(std::cmp::Ordering::Equal))
            .map(|s| s.0)
            .or(self.seed)
    }
}

// ---- Live atomic state read on the camera thread ----

static ENABLED: AtomicBool = AtomicBool::new(true);
static TARGET_DEG: [AtomicU32; 4] = [const { AtomicU32::new(0) }; 4];
static IN_VEHICLE: AtomicBool = AtomicBool::new(false);
static ORIG: [AtomicUsize; 3] = [const { AtomicUsize::new(0) }; 3];
static FP_HIP: [AtomicU32; 2] = [const { AtomicU32::new(0) }; 2];
static TP_HIP: Mutex<[Dwell; 4]> = Mutex::new([
    Dwell::new(Some(THIRD_FOOT_STOCK_VFOV)),
    Dwell::new(None),
    Dwell::new(Some(THIRD_FOOT_STOCK_VFOV)),
    Dwell::new(None),
]);
static START: LazyLock<Instant> = LazyLock::new(Instant::now);

fn publish_config(cfg: FovConfig) {
    ENABLED.store(cfg.enabled, Ordering::Release);
    for cam in Cam::ALL {
        TARGET_DEG[cam as usize].store(cfg.get(cam).to_bits(), Ordering::Release);
    }
}

fn current_target(cam: Cam) -> f32 {
    if !ENABLED.load(Ordering::Acquire) {
        return 0.0;
    }
    f32::from_bits(TARGET_DEG[cam as usize].load(Ordering::Acquire))
}

// ---- Vtable hook wrappers ----

struct Routine {
    name: &'static str,
    vtable_rva: usize,
    slot: usize,
    rva: usize,
    prologue: [u8; 9],
}

const ROUTINES: [Routine; 3] = [
    Routine {
        name: "first-person",
        vtable_rva: 0x65b5f10,
        slot: 25,
        rva: 0x420c260,
        prologue: [0x56, 0x53, 0x48, 0x81, 0xec, 0x98, 0x00, 0x00, 0x00],
    },
    Routine {
        name: "third-person",
        vtable_rva: 0x65b60b0,
        slot: 32,
        rva: 0x0fbcc20,
        prologue: [0x56, 0x48, 0x81, 0xec, 0x90, 0x00, 0x00, 0x00, 0xc5],
    },
    Routine {
        name: "third-person (derived)",
        vtable_rva: 0x63d96d0,
        slot: 32,
        rva: 0x3222d50,
        prologue: [0x41, 0x57, 0x41, 0x56, 0x41, 0x54, 0x56, 0x57, 0x55],
    },
];

#[inline(always)]
unsafe fn after(i: usize, cam: usize) {
    if cam < 0x10000 {
        return;
    }
    let p = (cam + VFOV_AT) as *mut f32;
    let v = unsafe { p.read_volatile() };
    if !v.is_finite() || !(MIN_VFOV..=MAX_VFOV).contains(&v) {
        return;
    }
    let veh = IN_VEHICLE.load(Ordering::Relaxed);
    let row = route(i, veh);
    let hip = if i == 0 {
        let (mult, zoom) = unsafe {
            (
                ((cam + FP_FOV_MULT_AT) as *const f32).read_volatile(),
                ((cam + FP_ZOOM_X_AT) as *const f32).read_volatile(),
            )
        };
        let slot = &FP_HIP[usize::from(veh)];
        let dynamic_active = veh && crate::drivecam::fov_scale_active();
        if !dynamic_active && first_person_unzoomed(mult, zoom, v) {
            slot.store(v.clamp(HIP_MIN, HIP_MAX).to_bits(), Ordering::Relaxed);
        }
        Some(f32::from_bits(slot.load(Ordering::Relaxed))).filter(|h| *h >= HIP_MIN)
    } else {
        let now = START.elapsed().as_secs_f64();
        TP_HIP.try_lock().ok().and_then(|mut d| {
            let dwell = &mut d[(i - 1) * 2 + usize::from(veh)];
            dwell.observe(v, now);
            dwell.hip()
        })
    };
    if let Some(nv) = remap(v, hip.unwrap_or(v), current_target(row)) {
        unsafe { p.write_volatile(nv) };
    }
}

type FinalizeFn = unsafe extern "system" fn(usize, usize, usize, usize) -> u64;

macro_rules! wrapper {
    ($name:ident, $i:expr) => {
        unsafe extern "system" fn $name(cam: usize, a: usize, b: usize, c: usize) -> u64 {
            let orig: FinalizeFn = unsafe { std::mem::transmute(ORIG[$i].load(Ordering::Acquire)) };
            let r = unsafe { orig(cam, a, b, c) };
            unsafe { after($i, cam) };
            r
        }
    };
}

wrapper!(hk_fin0, 0);
wrapper!(hk_fin1, 1);
wrapper!(hk_fin2, 2);

// ---- Safe memory reads & vtable patching (Windows) ----

#[cfg(windows)]
fn peek_bytes(addr: usize, buf: &mut [u8]) -> bool {
    use windows_sys::Win32::System::Diagnostics::Debug::ReadProcessMemory;
    use windows_sys::Win32::System::Threading::GetCurrentProcess;

    if addr < 0x10000 || buf.is_empty() {
        return false;
    }
    let mut got = 0usize;
    let ok = unsafe {
        ReadProcessMemory(
            GetCurrentProcess(),
            addr as *const _,
            buf.as_mut_ptr().cast(),
            buf.len(),
            &mut got,
        )
    };
    ok != 0 && got == buf.len()
}

#[cfg(not(windows))]
fn peek_bytes(_addr: usize, _buf: &mut [u8]) -> bool {
    false
}

#[cfg(windows)]
unsafe fn hook_vtable_slot(
    name: &str,
    vt_addr: usize,
    slot: usize,
    expected_fn: usize,
    new_fn: usize,
    orig_store: &AtomicUsize,
) -> bool {
    use windows_sys::Win32::System::Memory::{PAGE_READWRITE, VirtualProtect};

    let slot_addr = vt_addr + slot * std::mem::size_of::<usize>();
    let mut raw = [0u8; 8];
    if !peek_bytes(slot_addr, &mut raw) {
        tracing::warn!("fov: {name}: unreadable vtable slot {slot_addr:#x}");
        return false;
    }
    let cur = u64::from_le_bytes(raw) as usize;
    if cur != expected_fn {
        tracing::warn!(
            "fov: {name}: vtable slot {slot_addr:#x} holds {cur:#x}, expected {expected_fn:#x}; not hooked"
        );
        return false;
    }
    orig_store.store(cur, Ordering::Release);
    let mut old = 0u32;
    let ok = unsafe { VirtualProtect(slot_addr as *const _, 8, PAGE_READWRITE, &mut old) };
    if ok == 0 {
        orig_store.store(0, Ordering::Release);
        tracing::warn!("fov: {name}: VirtualProtect failed at {slot_addr:#x}");
        return false;
    }
    unsafe {
        std::ptr::write_volatile(slot_addr as *mut usize, new_fn);
        VirtualProtect(slot_addr as *const _, 8, old, &mut old);
    }
    true
}

#[cfg(not(windows))]
unsafe fn hook_vtable_slot(
    _name: &str,
    _vt_addr: usize,
    _slot: usize,
    _expected_fn: usize,
    _new_fn: usize,
    _orig_store: &AtomicUsize,
) -> bool {
    false
}

// ---- Background context & live fov.ini watcher thread ----

mod context {
    use super::*;

    const LOCAL_PLAYER: usize = 0x0ab5_6e38;
    const PED_COMP_STRIDE: usize = 0x0abb_eecc;
    const PED_COMP_MAP: usize = 0x0abb_eed8;
    const PED_COMP_POOLS: usize = 0x0abb_eee8;
    const PED_COMP_VEH_ALT: usize = 0x46;
    const PED_COMP_VEHICLE: usize = 0x47;
    const PED_IN_VEHICLE_BIT: u32 = 0x20;
    const ENTITY_TYPE_VEHICLE: u8 = 2;
    const ENTITY_TYPE_PED: u8 = 3;
    const INVALID_HANDLE_IDX: u32 = 0x0001_ffff;
    const POLL: Duration = Duration::from_millis(50);

    static STARTED: AtomicBool = AtomicBool::new(false);

    fn ptr_ok(at: u64) -> bool {
        at >= 0x1_0000 && (at >> 47) == 0 && (at & 3) == 0
    }

    fn u8_at(at: u64) -> Option<u8> {
        let mut b = [0u8; 1];
        peek_bytes(at as usize, &mut b).then_some(b[0])
    }

    fn u16_at(at: u64) -> Option<u16> {
        let mut b = [0u8; 2];
        peek_bytes(at as usize, &mut b).then(|| u16::from_le_bytes(b))
    }

    fn u32_at(at: u64) -> Option<u32> {
        let mut b = [0u8; 4];
        peek_bytes(at as usize, &mut b).then(|| u32::from_le_bytes(b))
    }

    fn u64_at(at: u64) -> Option<u64> {
        let mut b = [0u8; 8];
        peek_bytes(at as usize, &mut b).then(|| u64::from_le_bytes(b))
    }

    fn ped_comp(base: u64, handle: u32, comp_id: usize) -> Option<u64> {
        if handle & 0x003e_0000 != 0x0006_0000 {
            return None;
        }
        let idx = (handle & INVALID_HANDLE_IDX) as u64;
        if idx == u64::from(INVALID_HANDLE_IDX) {
            return None;
        }
        let stride = u32_at(base + PED_COMP_STRIDE as u64)? as u64;
        let map = u64_at(base + PED_COMP_MAP as u64)?;
        let pools = u64_at(base + PED_COMP_POOLS as u64)?;
        if !(1..=512).contains(&stride)
            || comp_id as u64 >= stride
            || map < 0x1_0000
            || map & 1 != 0
            || !ptr_ok(pools)
        {
            return None;
        }
        let slot = u16_at(map + 2 * (idx * stride + comp_id as u64))?;
        if slot == 0xffff {
            return None;
        }
        let pool = u64_at(pools + comp_id as u64 * 16)?;
        let size = u64_at(pools + comp_id as u64 * 16 + 8)?;
        if !ptr_ok(pool) || !(1..=0x4_0000).contains(&size) {
            return None;
        }
        let comp = pool.checked_add(u64::from(slot).checked_mul(size)?)?;
        ptr_ok(comp).then_some(comp)
    }

    fn is_vehicle(raw: u64) -> bool {
        let veh = raw & !0x0f;
        ptr_ok(veh) && u8_at(veh + 0x30) == Some(ENTITY_TYPE_VEHICLE)
    }

    fn in_vehicle_now(base: usize) -> Option<bool> {
        let base = base as u64;
        let player = u64_at(base + LOCAL_PLAYER as u64)?;
        if !ptr_ok(player) || u8_at(player + 0x30)? != ENTITY_TYPE_PED {
            return None;
        }
        let handle = u32_at(player + 0x9c)?;
        if let Some(comp) = ped_comp(base, handle, PED_COMP_VEHICLE)
            && u32_at(comp + 0x10).is_some_and(|flags| flags & PED_IN_VEHICLE_BIT != 0)
            && u64_at(comp + 0x898).is_some_and(is_vehicle)
        {
            return Some(true);
        }
        if let Some(comp) = ped_comp(base, handle, PED_COMP_VEH_ALT)
            && u8_at(comp + 0xdb2).is_some_and(|b| b & 1 != 0)
            && u64_at(comp + 0xda0).is_some_and(is_vehicle)
        {
            return Some(true);
        }
        Some(false)
    }

    pub fn start(base: usize, mut watcher: ConfigWatcher) {
        if STARTED.swap(true, Ordering::SeqCst) {
            return;
        }
        let _ = std::thread::Builder::new()
            .name("fov-watcher".into())
            .spawn(move || {
                let mut tick: u32 = 0;
                loop {
                    std::thread::sleep(POLL);
                    let veh = in_vehicle_now(base).unwrap_or(false);
                    if IN_VEHICLE.swap(veh, Ordering::Relaxed) != veh {
                        let (from, to) = if veh {
                            ("foot", "vehicle")
                        } else {
                            ("vehicle", "foot")
                        };
                        tracing::info!("fov: context {from} -> {to}");
                    }
                    tick = tick.wrapping_add(1);
                    if tick.is_multiple_of(10) && watcher.reload_if_changed(false) {
                        publish_config(watcher.current);
                        tracing::info!(
                            path = %watcher.path.display(),
                            settings = %watcher.current.summary(),
                            "fov: reloaded fov.ini"
                        );
                    }
                }
            });
    }
}

/// Whether `LARP_FOV` explicitly disables the FOV mod (`0`, `off`, `false`, `no`).
pub fn disabled_by_env(value: Option<&str>) -> bool {
    value.is_some_and(|v| {
        matches!(
            v.trim().to_ascii_lowercase().as_str(),
            "0" | "off" | "false" | "no"
        )
    })
}

/// Hooks the three gameplay camera finalize vtable slots in the title image at `base`
/// and starts the live `fov.ini` watcher (created beside `larp.exe` in `dir` if missing).
/// Returns `None` if disabled by `LARP_FOV=0` / `off`.
///
/// # Safety
/// `base` is the mapped title image, staying mapped for the process lifetime, and none of
/// its code has run yet.
pub unsafe fn install(base: usize, dir: &Path) -> Option<Hooked> {
    if disabled_by_env(std::env::var("LARP_FOV").ok().as_deref()) {
        return None;
    }
    let ini_path = dir.join("fov.ini");
    let watcher = ConfigWatcher::new(ini_path.clone());
    publish_config(watcher.current);

    let hooks: [usize; 3] = [
        hk_fin0 as *const () as usize,
        hk_fin1 as *const () as usize,
        hk_fin2 as *const () as usize,
    ];
    let mut done = 0usize;
    for (i, r) in ROUTINES.iter().enumerate() {
        let target = base + r.rva;
        let mut cur = [0u8; 9];
        if !peek_bytes(target, &mut cur) {
            tracing::warn!("fov: {} +{:#x} unreadable; not hooked", r.name, r.rva);
            continue;
        }
        if cur != r.prologue {
            tracing::warn!(
                "fov: {} +{:#x} starts {:02x?}, expected {:02x?}; not hooked",
                r.name,
                r.rva,
                cur,
                r.prologue
            );
            continue;
        }
        if unsafe {
            hook_vtable_slot(
                r.name,
                base + r.vtable_rva,
                r.slot,
                target,
                hooks[i],
                &ORIG[i],
            )
        } {
            done += 1;
        }
    }

    if done == 0 {
        return Some(Hooked::Differs);
    }
    tracing::info!(
        hooked = done,
        total = ROUTINES.len(),
        ini = %ini_path.display(),
        settings = %watcher.current.summary(),
        "fov: gameplay camera FOV hooks active"
    );
    context::start(base, watcher);
    Some(Hooked::Done(done))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn close(a: f32, b: f32, eps: f32) -> bool {
        (a - b).abs() < eps
    }

    #[test]
    fn degrees_and_vertical_fov_roundtrip() {
        assert!(close(hfov_to_vfov(90.0), 58.7155, 0.05));
        assert!(close(hfov_to_vfov(70.0), 42.98, 0.05));
        assert!(close(hfov_to_vfov(120.0), 88.497, 0.05));
        assert!(close(vfov_to_hfov(THIRD_FOOT_STOCK_VFOV), 78.7, 0.1));
        for h in [60.0, 79.4, 90.0, 105.0, 130.0] {
            assert!(close(vfov_to_hfov(hfov_to_vfov(h)), h, 1e-3), "{h}");
        }
    }

    #[test]
    fn default_writes_nothing_and_hipfire_lands_exact() {
        assert_eq!(remap(49.55, 49.55, 0.0), None);
        assert_eq!(remap(f32::NAN, 49.55, 95.0), None);
        assert_eq!(remap(0.5, 49.55, 95.0), None);
        for hip in [40.0, THIRD_FOOT_STOCK_VFOV, 54.0] {
            for deg in [60.0, 85.0, 95.0, 110.0, 130.0] {
                let out = remap(hip, hip, deg).unwrap();
                assert!(close(vfov_to_hfov(out), deg, 0.02));
            }
        }
    }

    #[test]
    fn aim_and_sprint_preserve_tan_ratio() {
        let hip = THIRD_FOOT_STOCK_VFOV;
        let out_hip = remap(hip, hip, 100.0).unwrap();
        for v in [32.8, 20.0, 5.0, 55.0] {
            let out = remap(v, hip, 100.0).unwrap();
            let want = tan_half(v) / tan_half(hip);
            let got = tan_half(out) / tan_half(out_hip);
            assert!(close(got, want, 1e-3), "{v}: {got} vs {want}");
        }
    }

    #[test]
    fn parse_default_template_and_custom_values() {
        assert_eq!(FovConfig::parse(FovConfig::default_ini()), FovConfig::default());

        let custom = "\u{feff}\
            # comment\r\n\
            enabled = true\r\n\
            third_person_foot = 90\r\n\
            third_person_vehicle = 95.5deg # inline\r\n\
            first_person_foot = 105°\r\n\
            first_person_vehicle = 150 ; clamped\r\n";
        let cfg = FovConfig::parse(custom);
        assert!(cfg.enabled);
        assert_eq!(cfg.third_person_foot, 90.0);
        assert_eq!(cfg.third_person_vehicle, 95.5);
        assert_eq!(cfg.first_person_foot, 105.0);
        assert_eq!(cfg.first_person_vehicle, MAX_DEG);

        let low_and_off = "enabled = off\nthird_person_foot = 40\nfirst_person_foot = default\n";
        let cfg2 = FovConfig::parse(low_and_off);
        assert!(!cfg2.enabled);
        assert_eq!(cfg2.third_person_foot, MIN_DEG);
        assert_eq!(cfg2.first_person_foot, 0.0);
    }

    #[test]
    fn parse_accepts_pengvin_alias_keys() {
        let ini = "fov_third_person_foot = 88\nfov_first_person_vehicle = 112\n";
        let cfg = FovConfig::parse(ini);
        assert_eq!(cfg.third_person_foot, 88.0);
        assert_eq!(cfg.first_person_vehicle, 112.0);
    }

    #[test]
    fn dwell_tracks_longest_plateau() {
        let mut d = Dwell::new(Some(THIRD_FOOT_STOCK_VFOV));
        assert_eq!(d.hip(), Some(THIRD_FOOT_STOCK_VFOV));
        let mut t = 0.0;
        let mut run = |d: &mut Dwell, v: f32, secs: f64| {
            let end = t + secs;
            while t < end {
                d.observe(v, t);
                t += 1.0 / 60.0;
            }
        };
        run(&mut d, 52.0, 8.0);
        run(&mut d, 32.8, 15.0);
        run(&mut d, 58.0, 4.0);
        assert!(close(d.hip().unwrap(), 52.0, 1e-3));
    }

    #[test]
    fn route_and_env_disable() {
        assert_eq!(route(0, false), Cam::FirstFoot);
        assert_eq!(route(0, true), Cam::FirstVehicle);
        assert_eq!(route(1, false), Cam::ThirdFoot);
        assert_eq!(route(1, true), Cam::ThirdVehicle);
        assert_eq!(route(2, true), Cam::ThirdVehicle);
        assert!(!disabled_by_env(None));
        assert!(!disabled_by_env(Some("1")));
        assert!(disabled_by_env(Some("0")));
        assert!(disabled_by_env(Some("off")));
    }

    #[test]
    fn watcher_creates_and_reloads_ini() {
        let dir = std::env::temp_dir().join(format!("larp-fov-test-{}", std::process::id()));
        let _ = fs::create_dir_all(&dir);
        let path = dir.join("fov.ini");
        let _ = fs::remove_file(&path);

        let mut w = ConfigWatcher::new(path.clone());
        assert!(path.exists());
        assert_eq!(w.current, FovConfig::default());

        fs::write(&path, "enabled = true\nfirst_person_foot = 100\nthird_person_foot = 92\n").unwrap();
        assert!(w.reload_if_changed(true));
        assert_eq!(w.current.first_person_foot, 100.0);
        assert_eq!(w.current.third_person_foot, 92.0);
        assert_eq!(w.current.first_person_vehicle, 0.0);

        let _ = fs::remove_file(&path);
        let _ = fs::remove_dir(&dir);
    }
}
