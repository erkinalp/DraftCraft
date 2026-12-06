#!/usr/bin/env bash
# Apply the SerenityOS std overlay to a rustup nightly, then link it as `serenity-std`.
#
#   ./apply.sh /path/to/toolchains/serenity-std
#
# The overlay is `library/` files from rust-lang/rust 61893d563 (1.102.0-nightly, 2026-12-04),
# patched to build std for the `x86_64-unknown-serenity` target spec. It is version-bound: a newer
# nightly needs the same hunks re-applied (the serenity arms are listed in README.md).
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
target="${1:?usage: apply.sh <toolchain dir to create>}"
lib="$target/lib/rustlib/src/rust/library"
[ -d "$lib" ] || { echo "no rust-src in $target: install the toolchain with --component rust-src first" >&2; exit 1; }

# 1. the std sources
cp -a "$here/overlay/." "$lib/"

# 2. the Cargo-level patch: std builds libc from the local new-layout checkout
grep -q 'libc = { path = ' "$lib/Cargo.toml" || \
    sed -i 's|^\[patch.crates-io\]$|[patch.crates-io]\nlibc = { path = "/home/erkinalp/cadcraft-port/libc-main" }|' "$lib/Cargo.toml"
# 3. every std-family crate requires that libc's version
sed -i 's/libc = { version = "0\.2[^"]*"/libc = { version = "1.0.0-alpha.5"/' \
    "$lib/std/Cargo.toml" "$lib/panic_abort/Cargo.toml" "$lib/panic_unwind/Cargo.toml" \
    "$lib/backtrace/Cargo.toml" "$lib/unwind/Cargo.toml" "$lib/std_detect/Cargo.toml" "$lib/test/Cargo.toml"
# 4. std's build script knows the target family
grep -q 'target_os == "serenity"' "$lib/std/build.rs" || \
    sed -i 's|        || target_os == "vexos"|        || target_os == "vexos"\n        || target_os == "serenity"|' "$lib/std/build.rs"

rustup toolchain link serenity-std "$target" 2>/dev/null || true
echo "applied; rustc +serenity-std -V -> $(rustc +serenity-std -V 2>/dev/null || echo '<not linked>')"
