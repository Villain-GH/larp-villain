//! The title's UI surface pool, for an output size other than 3840x2160
//! (retail build b99f876b74d4a77f, image offsets).
//!
//! The UI setup at 0x247AD10 makes two 3840x2160 UI surfaces (the UI is
//! authored at 4K) and two output-size targets in one pool, then asserts on
//! what is left of it (the `int3` at 0x247AF2D, exit code 0x80000003). The
//! pool is a constant: 0x5200000 on the Series S branch, 0x4000000 on the
//! Series X one, which only fits stock 4K. Any smaller output overruns it.
//!
//! Both constants (the immediates of two `mov`s) become the size the four
//! surfaces take: `round_up_2MiB(2 * surface(3840, 2160) + 2 * surface(w, h))`,
//! a surface being one RGBA8, 64 KiB-tiled and 64 KiB-aligned. (The other
//! half of the fix, the settings block's legacy UI size, is
//! `larp_hle::settings`.) The bytes are checked before they are written.

/// The Series S branch's `mov eax, imm32` and the Series X branch's `mov ecx, imm32`.
const SERIES_S: usize = 0x247_AD45;
const SERIES_X: usize = 0x247_AD4A;
const SERIES_S_STOCK: [u8; 5] = [0xB8, 0x00, 0x00, 0x20, 0x05];
const SERIES_X_STOCK: [u8; 5] = [0xB9, 0x00, 0x00, 0x00, 0x04];

/// The size the UI authors for.
pub const UI_SIZE: (u32, u32) = (3840, 2160);

/// Bytes of one RGBA8 UI surface of `w` x `h`: 128 x 128 pixel tiles of 64 KiB.
fn surface(w: u32, h: u32) -> u64 {
    u64::from(w.div_ceil(128)) * u64::from(h.div_ceil(128)) * 0x1_0000
}

/// The pool for an output of `w` x `h`; `None` at 4K, where the title's own stands.
pub fn pool_size(w: u32, h: u32) -> Option<u32> {
    if (w, h) == UI_SIZE {
        return None;
    }
    let bytes = 2 * surface(UI_SIZE.0, UI_SIZE.1) + 2 * surface(w, h);
    u32::try_from(bytes.next_multiple_of(0x20_0000)).ok()
}

/// What happened to the title's pool.
#[derive(Debug, PartialEq, Eq)]
pub enum Pool {
    /// The pool is the title's own (4K, or nothing asked).
    Stock,
    /// Both immediates now hold this many bytes.
    Sized(u32),
    /// Not written: why.
    Left(&'static str),
}

/// Sizes the pool for an output of `out` pixels.
///
/// # Safety
/// The image of `size` bytes at `base` stays mapped and no thread runs its
/// code yet.
pub unsafe fn apply(base: usize, size: usize, out: (u32, u32)) -> Pool {
    let Some(bytes) = pool_size(out.0, out.1) else {
        return Pool::Stock;
    };
    if SERIES_X + 5 > size {
        return Pool::Left("outside the image");
    }
    let new = |op: u8| {
        let mut code = [op, 0, 0, 0, 0];
        code[1..].copy_from_slice(&bytes.to_le_bytes());
        code
    };
    // SAFETY: inside the mapped image (checked above); `patch` compares the
    // stock bytes before it writes, and nothing runs yet.
    unsafe {
        let there = |at: usize| std::slice::from_raw_parts((base + at) as *const u8, 5);
        if there(SERIES_S) != SERIES_S_STOCK || there(SERIES_X) != SERIES_X_STOCK {
            return Pool::Left("the title's bytes are not the ones expected (another build?)");
        }
        if crate::detour::patch(base + SERIES_S, &SERIES_S_STOCK, &new(0xB8)).is_err()
            || crate::detour::patch(base + SERIES_X, &SERIES_X_STOCK, &new(0xB9)).is_err()
        {
            return Pool::Left("Windows would not make the code writable");
        }
    }
    Pool::Sized(bytes)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_pool_fits_two_ui_surfaces_and_two_output_targets() {
        assert_eq!(pool_size(3840, 2160), None);
        assert_eq!(pool_size(1920, 1080), Some(0x520_0000));
        assert_eq!(pool_size(2560, 1440), Some(0x5E0_0000));
        assert_eq!(pool_size(1664, 936), Some(0x4E0_0000));
        assert_eq!(pool_size(1280, 720), Some(0x480_0000));
    }

    #[test]
    fn the_stock_immediates_are_the_pools_of_the_two_consoles() {
        assert_eq!(u32::from_le_bytes(SERIES_S_STOCK[1..].try_into().unwrap()), 0x520_0000);
        assert_eq!(u32::from_le_bytes(SERIES_X_STOCK[1..].try_into().unwrap()), 0x400_0000);
    }
}
