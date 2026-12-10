//! What the windowing surface supplies to this portable layer.
//!
//! There is exactly one thing the portable code cannot answer for itself: how wide a string is in the OS's own font,
//! which only exists once a window does. A surface installs that metric with [`set`]; without one, text measures with
//! the built-in bitmap face (the host path, and `--shot`).

use std::sync::OnceLock;

/// The surface's answers.
#[derive(Clone, Copy, Default)]
pub struct Hooks {
    /// OS text width in pixels, `None` when the font database cannot be asked yet (headless).
    pub measure: Option<fn(&str, f64, bool) -> Option<f64>>,
    /// The OS "open file" dialog: (title, start directory, extensions) → the chosen path.
    pub open_file: Option<fn(&str, &str, &str) -> Option<String>>,
    /// The OS "save file" dialog: (title, start directory, suggested name) → the chosen path.
    pub save_file: Option<fn(&str, &str, &str) -> Option<String>>,
}

static HOOKS: OnceLock<Hooks> = OnceLock::new();

/// Install the surface's hooks. The first call wins; a second one is ignored (one window per process).
pub fn set(hooks: Hooks) {
    let _ = HOOKS.set(hooks);
}

/// Whether a surface installed its hooks.
pub fn installed() -> bool {
    HOOKS.get().is_some()
}

/// The OS text metric, when a surface installed one and it can answer.
pub fn measure(text: &str, size: f64, bold: bool) -> Option<f64> {
    let hooks = HOOKS.get()?;
    (hooks.measure?)(text, size, bold)
}

/// The OS file pickers (an app menu's Open/Save As), when a surface installed them.
pub fn open_file(title: &str, start_dir: &str, extensions: &str) -> Option<String> {
    (HOOKS.get()?.open_file?)(title, start_dir, extensions)
}

pub fn save_file(title: &str, start_dir: &str, suggested: &str) -> Option<String> {
    (HOOKS.get()?.save_file?)(title, start_dir, suggested)
}
