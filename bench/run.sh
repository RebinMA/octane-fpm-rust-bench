#!/usr/bin/env bash
# Benchmark one run mode.
#
#   bench/run.sh <mode> <base_url>
#   bench/run.sh fpm    http://127.0.0.1:8080
#   bench/run.sh octane http://127.0.0.1:8000
#
# For every endpoint x concurrency (10, 50, 100):
#   - 10 s warm-up (discarded)
#   - 3 x 30 s measured runs -> bench/results/<mode>/<endpoint>-c<c>-run<n>.json (oha JSON)
#   - peak RSS of the server processes, sampled every second -> ...-run<n>.rss.json
#   - the products table is reset (migrate:fresh --seed) before every POST run
# Plus once per mode: startup time, deploy size, app LOC, versions -> bench/results/<mode>/meta.json
#
# Environment overrides (useful for a quick smoke test, NOT for real results):
#   WARMUP=10s DURATION=30s RUNS=3 CONCURRENCY="10 50 100" ENDPOINTS="hello products-get products-post"
#   SERVER_CONTROL=1   0 = don't start/stop the server (startup time is then not measured)
#   KEEP_SERVER=0      1 = leave the server running afterwards
#   PHP_BIN=php        PHP CLI used for artisan (seeding)
set -euo pipefail

MODE="${1:?usage: bench/run.sh <mode> <base_url>}"
BASE_URL="${2:?usage: bench/run.sh <mode> <base_url>}"
BASE_URL="${BASE_URL%/}"

APP_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SERVER="$APP_ROOT/deploy/server.sh"
OUT="$APP_ROOT/bench/results/$MODE"

WARMUP="${WARMUP:-10s}"
DURATION="${DURATION:-30s}"
RUNS="${RUNS:-3}"
CONCURRENCY="${CONCURRENCY:-10 50 100}"
ENDPOINTS="${ENDPOINTS:-hello products-get products-post}"
SERVER_CONTROL="${SERVER_CONTROL:-1}"
KEEP_SERVER="${KEEP_SERVER:-0}"
PHP_BIN="${PHP_BIN:-php}"

POST_BODY='{"name":"Bench Product","sku":"BENCH-001","price":"49.99","stock":10,"category":"books","description":"Created by the load test."}'

ulimit -n 65536 2>/dev/null || ulimit -n 10240 2>/dev/null || true

log() { printf '[%s] %s\n' "$(date +%H:%M:%S)" "$*"; }
now_ms() { perl -MTime::HiRes=time -e 'printf "%d", time * 1000'; }

command -v oha >/dev/null || { echo "oha not found: brew install oha" >&2; exit 1; }

# ---------------------------------------------------------------------------
# Endpoint definitions: name -> method, path, expected status
# ---------------------------------------------------------------------------
endpoint_method() { case "$1" in products-post) echo POST ;; *) echo GET ;; esac; }
endpoint_path() {
    case "$1" in
        hello) echo "/api/hello" ;;
        products-get) echo "/api/products?category=books" ;;
        products-post) echo "/api/products" ;;
        *) echo "unknown endpoint $1" >&2; exit 2 ;;
    esac
}

reset_db() {
    (cd "$APP_ROOT" && "$PHP_BIN" artisan migrate:fresh --seed --force >/dev/null)
}

# oha_run <endpoint> <concurrency> <duration> <output-file|"">
oha_run() {
    local ep="$1" c="$2" dur="$3" outfile="$4"
    local args=(-z "$dur" -c "$c" --no-tui -w -H "Accept: application/json")
    if [[ "$(endpoint_method "$ep")" == POST ]]; then
        args+=(-m POST -T application/json -d "$POST_BODY")
    fi
    if [[ -n "$outfile" ]]; then
        args+=(--output-format json -o "$outfile")
    else
        args+=(--output-format quiet)
    fi
    oha "${args[@]}" "$BASE_URL$(endpoint_path "$ep")"
}

# Sum RSS (KB) of the given PIDs.
rss_kb() {
    local list; list="$(echo "$@" | xargs | tr ' ' ',')"
    [[ -z "$list" ]] && { echo 0; return; }
    ps -o rss= -p "$list" 2>/dev/null | awk '{s+=$1} END {print s+0}'
}

# rss_sampler <outfile>: every second, record peak RSS of server + helper processes.
rss_sampler() {
    local outfile="$1" peak=0 peak_extra=0 samples=0 cur cur_extra n
    while true; do
        cur="$(rss_kb $("$SERVER" "$MODE" pids))"
        cur_extra="$(rss_kb $("$SERVER" "$MODE" pids-extra))"
        n="$("$SERVER" "$MODE" pids | wc -l | tr -d ' ')"
        (( cur > peak )) && peak=$cur
        (( cur_extra > peak_extra )) && peak_extra=$cur_extra
        samples=$((samples + 1))
        printf '{"peak_rss_kb":%d,"peak_helper_rss_kb":%d,"server_processes":%d,"samples":%d}\n' \
            "$peak" "$peak_extra" "$n" "$samples" > "$outfile"
        sleep 1
    done
}

# ---------------------------------------------------------------------------
# Pre-flight
# ---------------------------------------------------------------------------
mkdir -p "$OUT"

for f in config.php events.php; do
    [[ -f "$APP_ROOT/bootstrap/cache/$f" ]] || { echo "bootstrap/cache/$f missing - run bench/prepare.sh first" >&2; exit 1; }
done
ls "$APP_ROOT"/bootstrap/cache/routes-*.php >/dev/null 2>&1 || { echo "route cache missing - run bench/prepare.sh first" >&2; exit 1; }

log "Resetting database"
reset_db

# ---------------------------------------------------------------------------
# Startup time: from launching the server until the first 200 from /api/hello
# ---------------------------------------------------------------------------
STARTUP_MS=null
if [[ "$SERVER_CONTROL" == 1 ]]; then
    log "Stopping any running $MODE server"
    "$SERVER" "$MODE" stop
    port="$(echo "$BASE_URL" | sed -E 's#.*:([0-9]+)$#\1#')"
    export BENCH_PORT="$port"
    if lsof -nP -iTCP:"$port" -sTCP:LISTEN >/dev/null 2>&1; then
        echo "Port $port is already in use by another process:" >&2
        lsof -nP -iTCP:"$port" -sTCP:LISTEN >&2
        exit 1
    fi
    log "Building $MODE server (not timed)"
    "$SERVER" "$MODE" build
    log "Starting $MODE server"
    t0="$(now_ms)"
    "$SERVER" "$MODE" start
    deadline=$(( t0 + 120000 ))
    until [[ "$(curl -s -o /dev/null -w '%{http_code}' "$BASE_URL/api/hello" || true)" == 200 ]]; do
        (( $(now_ms) > deadline )) && { echo "server did not become ready within 120s" >&2; exit 1; }
        sleep 0.01
    done
    STARTUP_MS=$(( $(now_ms) - t0 ))
    log "Startup time: ${STARTUP_MS} ms"
    if [[ "$KEEP_SERVER" != 1 ]]; then
        trap '"$SERVER" "$MODE" stop' EXIT
    fi
fi

# Sanity checks: the endpoints answer with the expected status before we measure anything.
for ep in $ENDPOINTS; do
    if [[ "$(endpoint_method "$ep")" == POST ]]; then
        code="$(curl -s -o /dev/null -w '%{http_code}' -X POST -H 'Accept: application/json' -H 'Content-Type: application/json' -d "$POST_BODY" "$BASE_URL$(endpoint_path "$ep")")"
        want=201
    else
        code="$(curl -s -o /dev/null -w '%{http_code}' -H 'Accept: application/json' "$BASE_URL$(endpoint_path "$ep")")"
        want=200
    fi
    [[ "$code" == "$want" ]] || { echo "sanity check failed: $ep returned $code (want $want)" >&2; exit 1; }
done
log "Sanity checks passed; server pids: $("$SERVER" "$MODE" pids | xargs)"

# ---------------------------------------------------------------------------
# Load tests
# ---------------------------------------------------------------------------
for ep in $ENDPOINTS; do
    for c in $CONCURRENCY; do
        [[ "$ep" == products-post ]] && reset_db
        log "$ep c=$c: warm-up $WARMUP"
        oha_run "$ep" "$c" "$WARMUP" ""

        for run in $(seq 1 "$RUNS"); do
            [[ "$ep" == products-post ]] && reset_db
            sleep 1
            base="$OUT/$ep-c$c-run$run"
            rss_sampler "$base.rss.json" &
            sampler_pid=$!
            log "$ep c=$c: run $run/$RUNS ($DURATION)"
            oha_run "$ep" "$c" "$DURATION" "$base.json"
            kill "$sampler_pid" 2>/dev/null; wait "$sampler_pid" 2>/dev/null || true
        done
    done
done

# Leave the table in its seeded state.
reset_db

# ---------------------------------------------------------------------------
# Static facts: deploy size, LOC, versions
# ---------------------------------------------------------------------------
kb() { du -sk "$1" 2>/dev/null | awk '{print $1}'; }
total_kb=$(kb "$APP_ROOT")
results_kb=$(kb "$APP_ROOT/bench/results")
runtime_kb=$(kb "$APP_ROOT/bench/.runtime" || echo 0)
logs_kb=$(kb "$APP_ROOT/storage/logs" || echo 0)
archive_kb=$(kb "$APP_ROOT/bench/results-archive" || echo 0)
git_kb=$(kb "$APP_ROOT/.git" || echo 0)
deploy_kb=$(( total_kb - results_kb - ${archive_kb:-0} - ${git_kb:-0} - ${runtime_kb:-0} - ${logs_kb:-0} ))
deploy_human="$(awk -v k="$deploy_kb" 'BEGIN { if (k >= 1048576) printf "%.1fG", k/1048576; else printf "%.0fM", k/1024 }')"
vendor_kb=$(kb "$APP_ROOT/vendor")
franken_kb=$( [[ -f "$APP_ROOT/frankenphp" ]] && kb "$APP_ROOT/frankenphp" || echo 0)
node_kb=$( [[ -d "$APP_ROOT/node_modules" ]] && kb "$APP_ROOT/node_modules" || echo 0)

LOC_ROOT="$APP_ROOT"
LOC_DIRS="app routes database"
LOC_EXT="php"

ver() { "$@" 2>/dev/null | head -1 | tr -d '"' || echo unknown; }
if [[ "$MODE" == fpm ]]; then
    php_runtime="$(ver "${PHP_FPM_BIN:-$HOME/Library/Application Support/Herd/bin/php86-fpm}" -v)"
elif [[ "$MODE" == octane ]]; then
    php_runtime="$(ver "$APP_ROOT/frankenphp" version)"
elif [[ "$MODE" == rust-release || "$MODE" == rust-release-pool ]]; then
    # The release binary is the whole deployment: run from an empty directory with only
    # environment variables, it serves every endpoint and reads/writes no other files.
    RUST_APP="${RUST_APP:-$(cd "$APP_ROOT/.." && pwd)/laravel-rust-api}"
    rust_bin="${RUST_BIN:-$RUST_APP/target/release/laravel-rust-api}"
    deploy_kb=$(kb "$rust_bin")
    deploy_human="$(awk -v k="$deploy_kb" 'BEGIN { if (k >= 1048576) printf "%.1fG", k/1048576; else printf "%.0fM", k/1024 }')"
    vendor_kb=0; franken_kb=0; node_kb=0
    LOC_ROOT="$RUST_APP"; LOC_DIRS="src database"; LOC_EXT="rs"
    db_pool=$([[ "$MODE" == rust-release-pool ]] && echo 100 || echo 10)
    php_runtime="release binary (cargo build --release), DB pool $db_pool, $(grep -A1 'name = "laravel-rust"' "$RUST_APP/Cargo.lock" | tail -1 | tr -d ' "' | sed 's/version=/laravel-rust /'), $(ver rustc --version)"
    # Measured once with: cargo clean && time cargo build --release (see README)...
    clean_build_s="$(cat "$APP_ROOT/bench/results/rust-clean-release-build-seconds.txt" 2>/dev/null || echo null)"
else
    php_runtime="n/a"
fi

if command -v cloc >/dev/null; then
    loc_tool=cloc
    loc=$(cd "$LOC_ROOT" && cloc --quiet --csv $LOC_DIRS | awk -F, '$2=="SUM"{print $5}')
else
    loc_tool="wc -l"
    loc=$(cd "$LOC_ROOT" && find $LOC_DIRS -type f -name "*.$LOC_EXT" -print0 | xargs -0 cat | wc -l | tr -d ' ')
fi

cat > "$OUT/meta.json" <<EOF
{
  "mode": "$MODE",
  "base_url": "$BASE_URL",
  "recorded_at": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
  "startup_ms": $STARTUP_MS,
  "deploy_size_kb": $deploy_kb,
  "deploy_size_human": "$deploy_human",
  "vendor_kb": $vendor_kb,
  "frankenphp_binary_kb": $franken_kb,
  "node_modules_kb": $node_kb,
  "app_loc": $loc,
  "app_loc_tool": "$loc_tool",
  "db_max_connections": ${db_pool:-null},
  "clean_release_build_s": ${clean_build_s:-null},
  "cpu": "$(sysctl -n machdep.cpu.brand_string)",
  "cores": $(sysctl -n hw.ncpu),
  "ram_gb": $(( $(sysctl -n hw.memsize) / 1073741824 )),
  "macos": "$(sw_vers -productVersion)",
  "php_runtime": "$php_runtime",
  "php_cli": "$(ver "$PHP_BIN" -v)",
  "laravel": "$(cd "$APP_ROOT" && "$PHP_BIN" artisan --version 2>/dev/null)",
  "mysql": "$(ver mysql --version)",
  "oha": "$(ver oha --version)",
  "warmup": "$WARMUP",
  "duration": "$DURATION",
  "runs": $RUNS
}
EOF
log "Wrote $OUT/meta.json (startup ${STARTUP_MS} ms, deploy $deploy_human, LOC $loc)"

"$APP_ROOT/bench/summarize" || true
log "Done."
