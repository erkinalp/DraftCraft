#!/bin/sh
# build-gui.sh — the SerenityOS window binary: engine + CPU raster + the LibGUI shim, one ELF.
#
# Needs, once, from the SerenityOS side (see README.md and the CadCraft port's OS-BUILD.md):
#   serenity/Build/x86_64clang/Root/{usr/lib/{libc.so,libgui.so,...},usr/include}
#   serenity/Toolchain/Local/clang, libcxx-headers, and LLVM 21 (clang++/ld.lld)
#
#   ports/serenity/build-gui.sh
set -eu
here="$(cd "$(dirname "$0")" && pwd)"
repo="$(cd "$here/../.." && pwd)"
cd "$repo"

export PATH="$here/bin:$HOME/.local/bin:$PATH"
export CARGO_INCREMENTAL=0
export CARGO_PROFILE_DEV_DEBUG=0
export SERENITY_ROOT="${SERENITY_ROOT:-$HOME/cadcraft-port/serenity}"
echo "[build-gui] $(date +%H:%M:%S) starting"
# CARGO_ARGS is split on purpose: `CARGO_ARGS="--features solids" ./build-gui.sh` builds the 3D solids
# (BOX, EXTRUDE, … and the Solid/Visualize tabs); the default build leaves the engine's solids off.
cargo +serenity-std build \
    --target "$here/targets/x86_64-unknown-serenity.json" \
    -Zjson-target-spec -Zbuild-std=std,panic_abort \
    -Zbuild-std-features=compiler-builtins-mem -j 6 \
    ${CARGO_ARGS:-} -p draftcraft-serenity
BIN=target/x86_64-unknown-serenity/debug/draftcraft-serenity
ls -l "$BIN"
mkdir -p "$here/stage/bin"
cp "$BIN" "$here/stage/bin/draftcraft-serenity"
