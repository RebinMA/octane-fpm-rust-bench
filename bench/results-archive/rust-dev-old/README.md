# Rust results served with `laravel serve` (superseded)

The first full run of the Laravel for Rust app. These numbers are **not** part of the published summary; the
`rust-release` and `rust-release-pool` modes in `bench/results/` replace them.

How this run differed:

- The app was started with **`laravel serve`**, the Laravel CLI's development server command. It builds with Cargo's
  *dev* profile and runs `target/debug/<app> serve`. To avoid measuring an unoptimized build, the harness set
  `CARGO_PROFILE_DEV_*` to Cargo's release values (opt-level 3, no debug assertions, overflow checks or debug info,
  16 codegen units, no incremental) and built into `target/bench/`. So the code was optimized, but it was served
  through the CLI and not through a `cargo build --release` artifact.
- Startup time (801 ms) included the CLI's cargo up-to-date check before the server launched.
- Deploy size (58 MB) counted the binary plus `public/`, `resources/views/` and `storage/`. The binary was later
  shown to need none of those at runtime.
- DB pool: framework default (10).

Everything else (endpoints, concurrency, warm-up, 3 × 30 s runs, reseeding before POST runs, RSS sampling) was the
same. The script version that produced these files is in this repository's history (commit `fc4cd8b`,
`deploy/server.sh` mode `rust`).
