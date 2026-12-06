# The `serenity-std` toolchain

`cargo +serenity-std … -Zbuild-std=std,panic_abort` compiles `libstd` from source for
`x86_64-unknown-serenity`. That needs a nightly whose bundled `library/` knows the target; upstream
rustc does not yet (rust-lang/rust#164483), so the toolchain is a **patched copy of a nightly**.

## What it is (measured, not assumed)

`~/.rustup/toolchains/serenity-std` is a `rustup toolchain link` to a 663 MB copy of an official
nightly. Its `bin/rustc` and `lib/librustc_driver-*.so` are byte-identical to the rustup download
(checked by SHA-256, see `../ENVIRONMENT.md`); the differences are in the bundled `library/`.

## The Nov 2026 build (nightly 1.101, 2026-11-06)

Six edits against its rustup source:

| File | Edit |
|---|---|
| `library/Cargo.toml` | `[patch.crates-io] libc = { path = "…/libc-main" }` |
| `std/Cargo.toml` | `libc` → `1.0.0-alpha.5` |
| `panic_abort/Cargo.toml`, `panic_unwind/Cargo.toml`, `backtrace/Cargo.toml` | same bump |
| `std/build.rs` | `|| target_os == "serenity"` |

That nightly's `library/` already carried serenity arms in ~16 `std` files (they are gone in 1.102).

## The 1.102 port (this directory)

1.102 restructured the unix extensions behind a per-OS `platform` module and dropped the serenity
arms. `overlay/` is the result of porting them back — the files are complete copies for
**rust-lang/rust `61893d563` (1.102.0-nightly, 2026-12-04)**:

- `std/src/os/serenity/{mod,fs,raw}.rs` from the 1.101 toolchain, plus the `os/mod.rs` and
  `os/unix/mod.rs` arms that name it;
- the `sys/*` serenity arms (args, fd, fs, io/error, pipe, process, random, thread, thread_local,
  paths, stack-overflow);
- `thread/unix.rs`: `set_name` (Serenity truncates names to 16 bytes, like Linux), `sleep_until`
  (`clock_nanosleep`), `gettid`;
- `fs/unix.rs`: `/proc/self/fd` paths and the POSIX `st_mtim`/`st_ctim` `FileAttr`;
- `stack_overflow/handler_signal.rs`: the signal handler's map flags, plus serenity legs of
  `get_stack_start`/`current_guard` returning `None` (Serenity's libc has no
  `pthread_getattr_np`, so guard-page introspection is unavailable — detection degrades, the build
  is not blocked).

`apply.sh <toolchain dir>` copies the overlay and makes the Cargo-level edits; then
`rustup toolchain link serenity-std <dir>`.

**Status:** with this overlay, `std`, `core`, `alloc`, `panic_abort` and `panic_unwind` compile for
the target. The full application build has not been observed to finish on this machine: rustc
SIGSEGVs on random later crates (write-fonts, skrifa, euclid, zerocopy) across ~12 attempts, 1–5
jobs. That is the host's compiler instability, not the overlay.

Rollback: `rustup toolchain link serenity-std ~/cadcraft-port/toolchains/serenity-std` (the 1.101
copy).
