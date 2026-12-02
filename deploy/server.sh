#!/usr/bin/env bash
# Start / stop / inspect a benchmark server.
#
#   deploy/server.sh <mode> start|stop|pids|status
#
# Modes:
#   fpm     nginx (127.0.0.1:${BENCH_PORT:-8080}) -> php-fpm (static pool, 2 x cores) over a unix socket
#   octane  Laravel Octane + FrankenPHP (127.0.0.1:${BENCH_PORT:-8000}), --workers = cores
#   rust-release       Laravel for Rust release binary (`cargo build --release`), run directly from
#                      target/release/ on 127.0.0.1:${BENCH_PORT:-8000}; env from deploy/rust/bench.env
#   rust-release-pool  The same, with DB_MAX_CONNECTIONS=100 (framework default: 10)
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
RUST_BIN="${RUST_BIN:-$RUST_APP/target/release/laravel-rust-api}"

# Same OPcache/ini overrides for every PHP SAPI.
export PHP_INI_SCAN_DIR="$APP_ROOT/deploy/php/conf.d"

mkdir -p "$RUNTIME"

mode="${1:?usage: server.sh <fpm|octane|rust-release|rust-release-pool> <build|start|stop|pids|pids-extra|status>}"
cmd="${2:?usage: server.sh <fpm|octane|rust-release|rust-release-pool> <build|start|stop|pids|pids-extra|status>}"

fpm_master_pid() { [[ -f "$RUNTIME/php-fpm.pid" ]] && cat "$RUNTIME/php-fpm.pid" || true; }
nginx_master_pid() { [[ -f "$RUNTIME/nginx.pid" ]] && cat "$RUNTIME/nginx.pid" || true; }
alive() { [[ -n "${1:-}" ]] && kill -0 "$1" 2>/dev/null; }

build() {
    case "$mode" in
        rust-release|rust-release-pool) (cd "$RUST_APP" && cargo build --release --quiet) ;;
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
        rust-release|rust-release-pool)
            [[ -x "$RUST_BIN" ]] || { echo "missing $RUST_BIN - run: deploy/server.sh $mode build" >&2; exit 1; }
            (
                cd "$RUST_APP"
                set -a
                . "$APP_ROOT/deploy/rust/bench.env"
                APP_URL="http://127.0.0.1:${BENCH_PORT:-8000}"
                SERVER_HOST=127.0.0.1
                SERVER_PORT="${BENCH_PORT:-8000}"
                if [[ "$mode" == rust-release-pool ]]; then DB_MAX_CONNECTIONS=100; fi
                set +a
                exec "$RUST_BIN" > "$RUNTIME/rust.log" 2>&1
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
        rust-release|rust-release-pool)
            local r; r="$(cat "$RUNTIME/rust.pid" 2>/dev/null || true)"
            alive "$r" && kill -TERM "$r" || true
            for _ in $(seq 1 100); do alive "$r" || break; sleep 0.1; done
            alive "$r" && kill -KILL "$r" || true
            pkill -f "$RUST_BIN" 2>/dev/null || true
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
        rust-release|rust-release-pool)
            local r; r="$(cat "$RUNTIME/rust.pid" 2>/dev/null || true)"
            alive "$r" && echo "$r" || true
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
        rust-release|rust-release-pool) ;;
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
