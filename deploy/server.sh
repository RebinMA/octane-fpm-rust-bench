#!/usr/bin/env bash
# Start / stop / inspect a benchmark server.
#
#   deploy/server.sh <mode> start|stop|pids|status
#
# Modes:
#   fpm     nginx (127.0.0.1:${BENCH_PORT:-8080}) -> php-fpm (static pool, 2 x cores) over a unix socket
#   octane  Laravel Octane + FrankenPHP (127.0.0.1:${BENCH_PORT:-8000}), --workers = cores
#   rust    Laravel for Rust via `laravel serve` (127.0.0.1:${BENCH_PORT:-8000}), env from deploy/rust/bench.env.
#           `laravel serve` builds with Cargo's dev profile; rust_env overrides that profile with
#           release settings so the served binary is optimized. Run `server.sh rust build` first
#           so the compile isn't counted as startup time (bench/run.sh does this).
#
# `pids` prints the PIDs whose RSS counts as "server memory" (php-fpm master +
# workers, the FrankenPHP process, or the Rust binary). `pids-extra` prints helper
# processes that are reported separately (nginx, the artisan octane supervisor).
#
# To add a mode, add a case to each function below.
set -euo pipefail

APP_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RUNTIME="$APP_ROOT/bench/.runtime"
CORES="$(sysctl -n hw.ncpu)"

PHP_BIN="${PHP_BIN:-php}"
PHP_FPM_BIN="${PHP_FPM_BIN:-$HOME/Library/Application Support/Herd/bin/php86-fpm}"
NGINX_BIN="${NGINX_BIN:-/opt/homebrew/bin/nginx}"
NGINX_PREFIX="${NGINX_PREFIX:-/opt/homebrew/etc/nginx}"
RUST_APP="${RUST_APP:-$(cd "$APP_ROOT/.." && pwd)/laravel-rust-api}"
LARAVEL_CLI="${LARAVEL_CLI:-$HOME/.laravel/bin/laravel}"

# Same OPcache/ini overrides for every PHP SAPI.
export PHP_INI_SCAN_DIR="$APP_ROOT/deploy/php/conf.d"

mkdir -p "$RUNTIME"

mode="${1:?usage: server.sh <fpm|octane|rust> <build|start|stop|pids|pids-extra|status>}"
cmd="${2:?usage: server.sh <fpm|octane|rust> <build|start|stop|pids|pids-extra|status>}"

fpm_master_pid() { [[ -f "$RUNTIME/php-fpm.pid" ]] && cat "$RUNTIME/php-fpm.pid" || true; }
nginx_master_pid() { [[ -f "$RUNTIME/nginx.pid" ]] && cat "$RUNTIME/nginx.pid" || true; }
alive() { [[ -n "${1:-}" ]] && kill -0 "$1" 2>/dev/null; }

# Release-equivalent settings for the dev profile `laravel serve` builds with (cargo's
# release defaults), in a separate target dir so the developer's debug build is untouched.
rust_env() {
    export CARGO_TARGET_DIR="$RUST_APP/target/bench"
    export CARGO_PROFILE_DEV_OPT_LEVEL=3
    export CARGO_PROFILE_DEV_DEBUG=false
    export CARGO_PROFILE_DEV_DEBUG_ASSERTIONS=false
    export CARGO_PROFILE_DEV_OVERFLOW_CHECKS=false
    export CARGO_PROFILE_DEV_INCREMENTAL=false
    export CARGO_PROFILE_DEV_CODEGEN_UNITS=16
}

build() {
    case "$mode" in
        rust) (cd "$RUST_APP" && rust_env && cargo build --quiet) ;;
        *) ;;
    esac
}

start() {
    case "$mode" in
        fpm)
            sed -e "s#__APP_ROOT__#$APP_ROOT#g" \
                -e "s#__RUNTIME__#$RUNTIME#g" \
                -e "s#__NGINX_PREFIX__#$NGINX_PREFIX#g" \
                -e "s#__PORT__#${BENCH_PORT:-8080}#g" \
                "$APP_ROOT/deploy/nginx/nginx.conf.template" > "$RUNTIME/nginx.conf"
            BENCH_RUNTIME="$RUNTIME" FPM_MAX_CHILDREN="$((CORES * 2))" \
                "$PHP_FPM_BIN" --fpm-config "$APP_ROOT/deploy/fpm/php-fpm.conf"
            "$NGINX_BIN" -p "$RUNTIME" -e "$RUNTIME/nginx-error.log" -c "$RUNTIME/nginx.conf"
            ;;
        octane)
            (cd "$APP_ROOT" && nohup "$PHP_BIN" artisan octane:start \
                --server=frankenphp --host=127.0.0.1 --port="${BENCH_PORT:-8000}" --workers="$CORES" \
                > "$RUNTIME/octane.log" 2>&1 & echo $! > "$RUNTIME/octane.pid")
            ;;
        rust)
            (
                cd "$RUST_APP"
                rust_env
                set -a
                . "$APP_ROOT/deploy/rust/bench.env"
                APP_URL="http://127.0.0.1:${BENCH_PORT:-8000}"
                set +a
                exec nohup "$LARAVEL_CLI" serve --host 127.0.0.1 --port "${BENCH_PORT:-8000}" > "$RUNTIME/rust.log" 2>&1
            ) &
            echo $! > "$RUNTIME/rust.pid"
            ;;
        *) echo "unknown mode: $mode" >&2; exit 2 ;;
    esac
}

stop() {
    case "$mode" in
        fpm)
            local n f
            n="$(nginx_master_pid)"; f="$(fpm_master_pid)"
            alive "$n" && kill -QUIT "$n" || true
            alive "$f" && kill -QUIT "$f" || true
            for _ in $(seq 1 50); do alive "$n" || alive "$f" || break; sleep 0.1; done
            rm -f "$RUNTIME/nginx.pid" "$RUNTIME/php-fpm.pid"
            ;;
        octane)
            (cd "$APP_ROOT" && "$PHP_BIN" artisan octane:stop --server=frankenphp >/dev/null 2>&1) || true
            local p; p="$(cat "$RUNTIME/octane.pid" 2>/dev/null || true)"
            for _ in $(seq 1 50); do alive "$p" || break; sleep 0.1; done
            alive "$p" && kill "$p" || true
            pkill -f "$APP_ROOT/frankenphp run" 2>/dev/null || true
            rm -f "$RUNTIME/octane.pid"
            ;;
        rust)
            local r; r="$(cat "$RUNTIME/rust.pid" 2>/dev/null || true)"
            alive "$r" && kill -TERM "$r" || true
            for _ in $(seq 1 100); do alive "$r" || break; sleep 0.1; done
            alive "$r" && kill -KILL "$r" || true
            pkill -f "$RUST_APP/target/bench/debug/" 2>/dev/null || true
            rm -f "$RUNTIME/rust.pid"
            ;;
        *) echo "unknown mode: $mode" >&2; exit 2 ;;
    esac
}

pids() {
    case "$mode" in
        fpm)
            local f; f="$(fpm_master_pid)"
            alive "$f" && { echo "$f"; pgrep -P "$f" || true; } || true
            ;;
        octane)
            pgrep -f "$APP_ROOT/frankenphp run" || true
            ;;
        rust)
            pgrep -f "$RUST_APP/target/bench/debug/" || true
            ;;
        *) echo "unknown mode: $mode" >&2; exit 2 ;;
    esac
}

pids_extra() {
    case "$mode" in
        fpm)
            local n; n="$(nginx_master_pid)"
            alive "$n" && { echo "$n"; pgrep -P "$n" || true; } || true
            ;;
        octane)
            local p; p="$(cat "$RUNTIME/octane.pid" 2>/dev/null || true)"
            alive "$p" && echo "$p" || true
            ;;
        rust) ;;
        *) echo "unknown mode: $mode" >&2; exit 2 ;;
    esac
}

case "$cmd" in
    build) build ;;
    start) start ;;
    stop) stop ;;
    pids) pids ;;
    pids-extra) pids_extra ;;
    status) echo "server pids: $(pids | xargs)"; echo "helper pids: $(pids_extra | xargs)" ;;
    *) echo "unknown command: $cmd" >&2; exit 2 ;;
esac
