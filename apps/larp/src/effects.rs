//! Title patches asked by the settings: the native upscaler (the title's own upscaler at render
//! ratio 1.0). Each compares the title's bytes first: another build of the title is left alone.

/// The image's bytes at `at`, if they are `bytes`.
fn matches(base: usize, size: usize, at: usize, bytes: &[u8]) -> bool {
    if at.checked_add(bytes.len()).is_none_or(|end| end > size) {
        return false;
    }
    // SAFETY: inside the mapped image (checked against its size).
    unsafe { std::slice::from_raw_parts((base + at) as *const u8, bytes.len()) == bytes }
}

/// Applies what the settings ask to the title image of `size` bytes at `base`. Call before the
/// title runs.
pub fn install(base: usize, size: usize) {
    if larp_hle::dlss::native_asked() {
        println!("title patch    {}", native_render(base, size));
    }
}

/// The title's own upscaler (TAA2, upscaler mode 6) keeps its render ratio in its object: the
/// function at +0x28f1e70 stores 2/3 (`0x3f2aaaab`) in `[rcx+0x90]` and derives `[rcx+0x94]`
/// from it; the render size it asks (+0x7e9440) and every buffer sized from the ratio come
/// from those. The stored 2/3 is made 1.0 for the settings' native upscaler: the world, and
/// the buffers beside it, are at the output size.
const TAA2_RATIO_SET: (usize, [u8; 14]) =
    (0x28f_1e70, [0x56, 0x48, 0x83, 0xec, 0x20, 0x48, 0x89, 0xce, 0xc7, 0x81, 0x90, 0x00, 0x00, 0x00]);
/// The stored ratio's bytes, just after those.
const TWO_THIRDS: [u8; 4] = 0x3f2a_aaab_u32.to_le_bytes();

fn native_render(base: usize, size: usize) -> String {
    let (at, head) = TAA2_RATIO_SET;
    if !matches(base, size, at, &head) || !matches(base, size, at + head.len(), &TWO_THIRDS) {
        return "native upscaler left out: the title's bytes are not the ones expected (another build?)".into();
    }
    // SAFETY: the 4-byte immediate of one instruction of this image (compared above); no title
    // code runs yet.
    if let Err(e) = unsafe { larp_loader::patch(base + at + head.len(), &TWO_THIRDS, &1.0_f32.to_le_bytes()) } {
        return format!("native upscaler: title+{:#x} not patched: {e}", at + head.len());
    }
    "native upscaler: the title's own upscaler renders at the output size (ratio 1.0)".into()
}
