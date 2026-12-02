# octane-fpm-rust-bench

The same small Laravel JSON API, served three ways and load-tested with the same script on the same machine:

1. **PHP-FPM + nginx**: classic Laravel hosting.
2. **Laravel Octane + FrankenPHP**: Laravel kept in memory in long-lived workers.
3. **Laravel for Rust**, as a `cargo build --release` binary, both with the framework's default DB pool (10) and
   with a pool of 100. The Rust app is in the companion repository
   **[laravel-rust-api](https://github.com/RebinMA/laravel-rust-api)**.

Every version is deliberately ordinary framework code with no hand-tuning:

- **PHP:** Eloquent, Form Requests, migrations and seeders.
- **Rust:** `#[model]`, `Valid<T>`, `Query<T>` and `create!`.

All three use the same MySQL database, schema and 10,000-row seed, return the same JSON, and apply the same
validation rules (see the [parity contract](#parity-contract)). The original brief is in
[laravel-php-benchmark-spec.md](laravel-php-benchmark-spec.md). This repository holds the PHP app, the deployment
configs for all three modes, the benchmark harness and the full raw results.

## Results

Load tool: [oha](https://github.com/hatoo/oha), HTTP/1.1 with keep-alive, `Accept: application/json`. For every
endpoint and concurrency level (10, 50, 100) there is a 10 s warm-up, then 3 measured runs of 30 s each; the median
is shown. Every one of the 108 measured runs (27 per mode) got the expected status (200 or 201) for 100% of requests. All three
modes ran with the same final application and database configuration.
Raw oha output for each run is in [bench/results/](bench/results/); [summary.md](bench/results/summary.md) and
[summary.csv](bench/results/summary.csv) have every run.

Machine: Apple M5 Pro (15 cores), 48 GB RAM, macOS 27.2. oha, the server and MySQL 8.4 all share the machine.

### Throughput (requests/second, median of 3 × 30 s runs)

| Endpoint | Concurrency | PHP-FPM + nginx | Octane + FrankenPHP | Rust (pool 10) | Rust (pool 100) | Rust vs Octane (pool 10 / 100) | Rust vs FPM (pool 10 / 100) |
|---|---:|---:|---:|---:|---:|---:|---:|
| `GET /api/hello` | 10 | 9,888 | 18,572 | **84,440** | **85,036** | 4.5× / 4.6× | 8.5× / 8.6× |
| `GET /api/hello` | 50 | 12,898 | 24,480 | **148,682** | **147,827** | 6.1× / 6.0× | 11.5× / 11.5× |
| `GET /api/hello` | 100 | 13,357 | 25,065 | **156,020** | **154,611** | 6.2× / 6.2× | 11.7× / 11.6× |
| `GET /api/products?category=books` | 10 | 3,544 | 5,104 | **31,583** | **33,587** | 6.2× / 6.6× | 8.9× / 9.5× |
| `GET /api/products?category=books` | 50 | 4,423 | 5,837 | **29,936** | **29,557** | 5.1× / 5.1× | 6.8× / 6.7× |
| `GET /api/products?category=books` | 100 | 4,389 | 5,820 | **30,073** | **29,167** | 5.2× / 5.0× | 6.9× / 6.6× |
| `POST /api/products` | 10 | 3,962 | 7,213 | **13,157** | **18,512** | 1.8× / 2.6× | 3.3× / 4.7× |
| `POST /api/products` | 50 | 5,412 | 7,918 | **15,142** | **21,610** | 1.9× / 2.7× | 2.8× / 4.0× |
| `POST /api/products` | 100 | 5,324 | 8,033 | **16,151** | **22,720** | 2.0× / 2.8× | 3.0× / 4.3× |


### Latency (p50 / p99 in ms, median of 3 runs)

| Endpoint | Concurrency | PHP-FPM + nginx | Octane + FrankenPHP | Rust (pool 10) | Rust (pool 100) |
|---|---:|---:|---:|---:|---:|
| `GET /api/hello` | 10 | 1.00 / 1.30 | 0.53 / 0.82 | 0.11 / 0.19 | 0.11 / 0.18 |
| `GET /api/hello` | 50 | 3.28 / 19.92 | 1.89 / 4.70 | 0.33 / 0.58 | 0.33 / 0.60 |
| `GET /api/hello` | 100 | 6.86 / 26.84 | 3.79 / 8.10 | 0.62 / 1.25 | 0.62 / 1.30 |
| `GET /api/products?category=books` | 10 | 2.79 / 3.56 | 1.93 / 2.64 | 0.27 / 0.58 | 0.27 / 0.42 |
| `GET /api/products?category=books` | 50 | 10.99 / 20.35 | 8.46 / 12.28 | 1.26 / 23.23 | 1.00 / 30.07 |
| `GET /api/products?category=books` | 100 | 22.31 / 33.64 | 16.98 / 21.92 | 2.54 / 26.05 | 2.04 / 31.11 |
| `POST /api/products` | 10 | 2.49 / 3.20 | 1.33 / 1.91 | 0.52 / 4.98 | 0.47 / 1.80 |
| `POST /api/products` | 50 | 9.08 / 13.18 | 5.17 / 24.31 | 2.36 / 24.09 | 1.50 / 8.79 |
| `POST /api/products` | 100 | 18.38 / 26.01 | 10.09 / 48.41 | 4.80 / 54.37 | 3.29 / 21.32 |

### Memory (peak RSS of the server processes in MB, median of 3 runs)

| Endpoint | Concurrency | PHP-FPM + nginx | Octane + FrankenPHP | Rust (pool 10) | Rust (pool 100) |
|---|---:|---:|---:|---:|---:|
| `GET /api/hello` | 10 | 640 | 185 | 32 | 32 |
| `GET /api/hello` | 50 | 640 | 188 | 39 | 39 |
| `GET /api/hello` | 100 | 640 | 189 | 43 | 43 |
| `GET /api/products?category=books` | 10 | 781 | 234 | 54 | 53 |
| `GET /api/products?category=books` | 50 | 781 | 260 | 57 | 65 |
| `GET /api/products?category=books` | 100 | 781 | 264 | 82 | 72 |
| `POST /api/products` | 10 | 804 | 264 | 81 | 73 |
| `POST /api/products` | 50 | 804 | 264 | 80 | 74 |
| `POST /api/products` | 100 | 804 | 264 | 80 | 75 |

### Startup, size, build and code

| | PHP-FPM + nginx | Octane + FrankenPHP | Rust (pool 10) | Rust (pool 100) |
|---|---:|---:|---:|---:|
| Startup (launch → first 200, single measurement) | 161 ms | 412 ms | 629 ms | 890 ms |
| Deploy size | 268 MB (app + `vendor/` + FrankenPHP binary) | 268 MB | 57 MB (the binary alone) | 57 MB |
| Clean build | n/a | n/a | 52.2 s (`cargo build --release`) | same build |
| DB connections | 1 per FPM worker (up to 30) | 1 per worker (15) | pool of 10 (default) | pool of 100 |
| App code (lines, `wc -l`) | 571 | 571 | 430 | 430 |
| Success rate (27 runs per mode) | 100% | 100% | 100% | 100% |

Memory for PHP-FPM is the php-fpm master and its 30 workers; nginx adds about 70 MB more and is reported separately in
the `.rss.json` files. Summing per-process RSS counts shared pages such as OPcache once per worker, so the FPM figure
overstates the memory it actually uses. Octane and the Rust binary each run as one process.

### What the numbers say

- **Framework overhead (`/api/hello`):** Octane gets about 1.9× FPM's throughput by not booting Laravel on every
  request. Rust is another 6.1–6.2× beyond Octane at 50–100 connections, at about 150k req/s, with sub-millisecond
  p99 latency at 10–50 connections. The pool size makes no difference here, since no query runs.
- **Database read (`/api/products`):** Rust is 5.0–6.6× Octane and 6.6–9.5× FPM, at about 30k req/s. Raising the pool from
  10 to 100 changes throughput by only -3% to +6%, and p99 stays at 23–31 ms at 50–100 connections in
  both modes, while p50 is 1–2.5 ms. **So the pool is not what causes this latency tail.** Something else does,
  perhaps MySQL itself or contention between the server, MySQL and oha on the same 15 cores, but this benchmark
  doesn't isolate it.
- **Database write (`POST /api/products`):** this is where the pool matters. With the default 10 connections Rust
  manages 13.2k–16.2k req/s (1.8–2.0× Octane). With 100 connections it manages
  18.5k–22.7k req/s (+41% to +43%, now 2.6–2.8× Octane), and p99 at 100 connections drops from
  54 ms to 21 ms. This suggests that with only 10 connections, requests queue for a free connection while other
  inserts commit.
- **FPM stops scaling at about 50 concurrent connections:** a static pool of 30 workers is saturated, and extra
  clients queue.
- **Memory:** Rust uses 32–82 MB, Octane 185–264 MB, and FPM 640–804 MB (overstated, as noted above).
- **Startup:** FPM is fastest (161 ms), then Octane (412 ms). The Rust binary took 629 ms and 890 ms in its two
  modes. Each is a single measurement, so the difference between the two Rust modes is noise.
- **Deploy size:** the Rust release binary is the entire deployment, 57 MB. Started from an empty directory with
  only environment variables, it serves every endpoint and reads or writes no other files. The PHP app is 268 MB:
  209 MB of FrankenPHP binary (also counted for FPM, since it's the same directory), 57 MB of `vendor/` and the app
  itself.

### Run-to-run variation

The PHP modes were benchmarked twice: first before `DB_TIMEZONE=+00:00` was added to the PHP app's MySQL connection,
and again with the final configuration, the one the Rust runs use. The tables above are from the re-run.
The first run is kept in
[bench/results-archive/2026-12-01-before-db-timezone/](bench/results-archive/2026-12-01-before-db-timezone/).

| Mode | Endpoint | Concurrency | First run (req/s) | Re-run (req/s) | Change |
|---|---|---:|---:|---:|---:|
| PHP-FPM | `GET /api/hello` | 10 | 9,580 | 9,888 | +3.2% |
| PHP-FPM | `GET /api/hello` | 50 | 11,566 | 12,898 | +11.5% |
| PHP-FPM | `GET /api/hello` | 100 | 11,701 | 13,357 | +14.1% |
| PHP-FPM | `GET /api/products?category=books` | 10 | 3,323 | 3,544 | +6.7% |
| PHP-FPM | `GET /api/products?category=books` | 50 | 3,760 | 4,423 | +17.6% |
| PHP-FPM | `GET /api/products?category=books` | 100 | 3,835 | 4,389 | +14.5% |
| PHP-FPM | `POST /api/products` | 10 | 3,832 | 3,962 | +3.4% |
| PHP-FPM | `POST /api/products` | 50 | 4,823 | 5,412 | +12.2% |
| PHP-FPM | `POST /api/products` | 100 | 4,894 | 5,324 | +8.8% |
| Octane | `GET /api/hello` | 10 | 18,556 | 18,572 | +0.1% |
| Octane | `GET /api/hello` | 50 | 24,738 | 24,480 | -1.0% |
| Octane | `GET /api/hello` | 100 | 25,184 | 25,065 | -0.5% |
| Octane | `GET /api/products?category=books` | 10 | 5,139 | 5,104 | -0.7% |
| Octane | `GET /api/products?category=books` | 50 | 5,789 | 5,837 | +0.8% |
| Octane | `GET /api/products?category=books` | 100 | 5,813 | 5,820 | +0.1% |
| Octane | `POST /api/products` | 10 | 7,137 | 7,213 | +1.1% |
| Octane | `POST /api/products` | 50 | 8,929 | 7,918 | -11.3% |
| Octane | `POST /api/products` | 100 | 8,008 | 8,033 | +0.3% |

FPM was 3–18% faster in the re-run on every endpoint, including `/api/hello`, which never touches the database. So
the difference comes from the state of the machine (background load, temperature), not from the time-zone setting.
Laravel sends `time_zone` inside the `SET NAMES ...` statement it already runs on each new connection, so no extra
query is involved. Octane stayed within ±1%, except `POST` at 50 connections (−11%). Single-machine results like
these carry roughly **±10–15% noise** between sessions, so treat small differences accordingly. The gaps between the
modes (1.8× to 12×) are far larger than that.

The first Rust run, served with `laravel serve` and not a release binary, is archived in
[bench/results-archive/rust-dev-old/](bench/results-archive/rust-dev-old/) and isn't part of the summary.

### Reproduce

```sh
bench/prepare.sh                                  # production install + caches + seed
bench/run.sh fpm    http://127.0.0.1:8081
bench/run.sh octane http://127.0.0.1:8001
export RUST_APP=/path/to/laravel-rust-api                # default: ../laravel-rust-api
bench/run.sh rust-release      http://127.0.0.1:8000     # builds with cargo build --release first
bench/run.sh rust-release-pool http://127.0.0.1:8000
```

Each mode takes about 16 minutes. The details are below.

## Machine and versions

| | |
|---|---|
| CPU | Apple M5 Pro (`sysctl -n machdep.cpu.brand_string`) |
| Cores | 15 (`hw.ncpu`) |
| RAM | 48 GB |
| macOS | 27.2 |
| PHP (CLI, artisan) | 8.6.0 (Laravel Herd build) |
| PHP (FPM mode) | 8.6.0 `php86-fpm` (Laravel Herd build) |
| PHP (Octane mode) | 8.6.0 embedded in FrankenPHP v1.14.0 (Caddy v2.11.9) |
| nginx | 1.31.5 (Homebrew) |
| Laravel | 13.45.0 |
| Laravel Octane | 2.26.0 |
| MySQL | 8.4.11 (Homebrew `mysql@8.4`) |
| Laravel for Rust | `laravel-rust` 0.1.3, release profile (Cargo defaults) |
| Rust | rustc 1.100.1 |
| oha | 1.17.0 |

`bench/results/<mode>/meta.json` records the exact versions of every run.

**Why Herd's php-fpm instead of Homebrew's:** the spec asks for Homebrew. Homebrew's
installed `php` was 8.5.10, while FrankenPHP embeds PHP 8.6.0. Herd's `php86-fpm` is also
8.6.0, so **both modes run the same PHP version**. The FPM binary is configurable
(`PHP_FPM_BIN=/opt/homebrew/opt/php/sbin/php-fpm`). nginx is from Homebrew.

## The PHP app

| Endpoint | What it does |
|---|---|
| `GET /api/hello` | `{"message": "Hello, world!"}`. Measures raw framework overhead. |
| `GET /api/products?category=books` | `Product::where('category', $c)->orderBy('id')->limit(20)->get()`, returned as a bare JSON array. Returns 422 if `category` is missing or invalid. |
| `POST /api/products` | Validates with `StoreProductRequest`, then runs `Product::create()`. Returns 201 with the product, or Laravel's standard 422 JSON. |

Code: [routes/api.php](routes/api.php), [ProductController](app/Http/Controllers/ProductController.php),
[Product](app/Models/Product.php), [StoreProductRequest](app/Http/Requests/StoreProductRequest.php),
[IndexProductRequest](app/Http/Requests/IndexProductRequest.php),
[migration](database/migrations), [ProductSeeder](database/seeders/ProductSeeder.php).

- **Routes:** API routes are registered in `bootstrap/app.php` (`api:` routing), not through
  `install:api`, which would pull in Sanctum for no reason. The `api` middleware group has no
  throttle middleware; `php artisan route:list --path=api -v` shows only `api`.
- **Errors:** every `api/*` request gets JSON errors, even without an `Accept` header.
- **Model casts:** `price` is cast `decimal:2` (a string such as `"19.99"`) and `stock` is cast
  `integer`. A default of `description => null` means a created product always serializes
  with all 9 keys.

### Tests

The tests run against a separate MySQL database, `bench_test` (set in `phpunit.xml`). They need
dev dependencies:

```sh
bench/dev.sh            # composer install (with dev) + optimize:clear
php artisan test        # 10 Pest feature tests
bench/prepare.sh        # back to the production state before benchmarking
```

## Setup from scratch

```sh
brew install oha mysql@8.4 nginx && brew services start mysql@8.4
# PHP 8.6 + php86-fpm: Laravel Herd (or set PHP_FPM_BIN to another php-fpm 8.6)
mysql -uroot -e 'CREATE DATABASE bench; CREATE DATABASE bench_test;'
cp .env.example .env && php artisan key:generate    # .env is already production-configured
composer install
php artisan octane:install --server=frankenphp -n    # downloads ./frankenphp
bench/prepare.sh   # composer install --no-dev -o, config/route/event cache, migrate:fresh --seed
```

## Running the servers manually

```sh
deploy/server.sh fpm start      # nginx 127.0.0.1:8080 -> php-fpm (unix socket)
deploy/server.sh fpm stop
deploy/server.sh octane start   # Octane + FrankenPHP on 127.0.0.1:8000
deploy/server.sh octane stop
deploy/server.sh rust-release build   # cargo build --release in ../laravel-rust-api
deploy/server.sh rust-release start   # target/release/laravel-rust-api on 127.0.0.1:8000
deploy/server.sh <mode> status  # PIDs that count toward memory
BENCH_PORT=8081 deploy/server.sh fpm start   # any other port
```

The script starts **its own** php-fpm and nginx instances with the repo's configs. It never
touches the Homebrew services or their global config files. Runtime files (pid, socket,
rendered nginx.conf, logs) go to `bench/.runtime/`.

## Running the benchmark

```sh
bench/prepare.sh
bench/run.sh fpm    http://127.0.0.1:8080
bench/run.sh octane http://127.0.0.1:8000
bench/summarize     # also runs automatically at the end of run.sh
```

`run.sh` starts the server itself, because it measures startup time. It picks the port from the
base URL. On this machine 8080 (Homebrew nginx) and 8000 (the Rust app) were taken, so the
recorded results used **8081 (fpm)** and **8001 (octane)**. The port has no effect on performance.

For each endpoint (`hello`, `products-get`, `products-post`) at concurrency 10, 50 and 100:

1. A 10 s warm-up, whose results are discarded.
2. Three 30 s runs with `oha -z 30s -c N -w --output-format json`. The `-w` flag waits for
   in-flight requests at the deadline instead of counting them as errors.
3. Every second during each run, the RSS of the server processes is summed and the peak kept.
   - fpm: the php-fpm master and all workers. nginx is recorded separately as `peak_helper_rss_kb`.
   - octane: the FrankenPHP process. The `artisan octane:start` supervisor is recorded
     separately as the helper.
4. Before each POST run (and its warm-up), `php artisan migrate:fresh --seed --force` resets
   the table to the same 10,000 rows.

All requests send `Accept: application/json`. The POST body is the spec's body.

Once per mode it also records:
- **Startup time:** from launching the server until the first 200 from `/api/hello`.
- **Deploy size:** `du -sk` of the repo minus `.git`, `bench/results`, `bench/results-archive`, `bench/.runtime` and `storage/logs`. This includes
  `vendor/` (no-dev) and the 209 MB `frankenphp` binary; `meta.json` breaks both out.
- **App LOC:** `cloc` over `app/ routes/ database/` if installed, otherwise `wc -l` of the PHP files.

Quick smoke test (not real results): `WARMUP=2s DURATION=3s RUNS=1 bench/run.sh octane http://127.0.0.1:8001`.

### Result files

| File | Contents |
|---|---|
| `bench/results/summary.md` | Readable: median table, per-mode facts, every run, and a warning banner if any run failed |
| `bench/results/summary.csv` | One row per run: `mode, endpoint, concurrency, run, requests_per_sec, p50_ms, p99_ms, success_rate, peak_rss_mb, flag` |
| `bench/results/summary_median.csv` | Median of the 3 runs for each mode, endpoint and concurrency |
| `bench/results/<mode>/<endpoint>-c<c>-run<n>.json` | Raw oha output |
| `bench/results/<mode>/<endpoint>-c<c>-run<n>.rss.json` | Peak RSS |
| `bench/results/<mode>/meta.json` | Startup, deploy size, LOC, versions |

`success_rate` is the percentage of requests that got the **expected status** (200, or 201
for POST). It's computed by `bench/summarize`, because oha's own `successRate` counts 4xx/5xx
responses as successes. Any run below 100% gets a `flag` entry, a `FLAGGED` entry in the
median table, and a warning banner. Nothing is dropped.

## Configuration: every non-default value and why

### `.env` (production)

| Key | Value | Why |
|---|---|---|
| `APP_ENV` | `production` | Required by the spec |
| `APP_DEBUG` | `false` | Required by the spec; no debug overhead or stack traces |
| `LOG_LEVEL` | `error` | Required by the spec |
| `CACHE_STORE` | `array` | Spec: no external cache store |
| `SESSION_DRIVER` | `array` | Spec: stateless; the default `database` driver would query MySQL |
| `QUEUE_CONNECTION` | `sync` | Spec |
| `DB_DATABASE` | `bench` | Spec |
| `DB_SOCKET` | `/tmp/mysql.sock` | **Needed for correct results**, see below |
| `DB_TIMEZONE` (config default `+00:00`) | `+00:00` | MySQL session time zone = the app's UTC. Without it, `TIMESTAMP` values are stored in the server's local zone (+03 here) and a UTC client such as the Rust app (sqlx always uses `+00:00`) reads them shifted by 3 h. Laravel sends it in the `SET NAMES ...` statement it already runs per connection, so it costs no extra query. |
| `OCTANE_SERVER` | `frankenphp` | Octane mode |

**Why `DB_SOCKET`:** php-fpm opens a new MySQL connection on every request. Over TCP to
127.0.0.1, each closed connection leaves a socket in TIME_WAIT for 30 s (macOS MSL is 15 s).
macOS has only about 16k ephemeral ports (49152–65535), so a few seconds at thousands of
req/s exhausts them, and requests fail with 500 errors (`SQLSTATE[HY000] [2002] Can't assign
requested address`). A smoke test without this setting had 13% 500s on `products-get`.
Connecting over MySQL's Unix socket is Laravel's standard `DB_SOCKET` option and the normal
choice when MySQL runs on the same host. It's used in **both** modes so they're comparable.
Octane keeps one persistent connection per worker, so it wouldn't hit this problem either way.

### Build and caches ([bench/prepare.sh](bench/prepare.sh))

`composer install --no-dev --optimize-autoloader`, then `config:cache`, `route:cache` and `event:cache`.

`fakerphp/faker` is in `require` rather than `require-dev`. The seeder uses Faker and has to run
in the production (`--no-dev`) install before every POST run.

### PHP ini ([deploy/php/conf.d/99-bench.ini](deploy/php/conf.d/99-bench.ini))

Both modes load this file through `PHP_INI_SCAN_DIR`. Neither Herd's php-fpm nor FrankenPHP
loads any other `php.ini` in this setup ("Loaded Configuration File: (none)"), so the runtime
settings are identical.

| Setting | Value | Default | Why |
|---|---|---|---|
| `opcache.enable` | 1 | 1 | Spec |
| `opcache.enable_cli` | 0 | 0 | |
| `opcache.validate_timestamps` | 0 | 1 | Spec: never stat() source files |
| `opcache.revalidate_freq` | 0 | 2 | Irrelevant with validate_timestamps=0 |
| `opcache.memory_consumption` | 256 | 128 | Room for all of Laravel and vendor, so nothing is evicted |
| `opcache.interned_strings_buffer` | 32 | 8 | Laravel interns many strings |
| `opcache.max_accelerated_files` | 20000 | 10000 | vendor has more than 10k files |
| `opcache.save_comments` | 1 | 1 | Required by attribute/annotation readers |
| `opcache.jit` | disable | disable | Typical Laravel deployments don't enable JIT |
| `opcache.jit_buffer_size` | 0 | 0 | |
| `zend.assertions` | -1 | 1 | Production value (php.ini-production) |
| `display_errors` / `display_startup_errors` | Off | On | Production value |
| `log_errors` | On | On | |
| `error_reporting` | `E_ALL & ~E_DEPRECATED` | E_ALL | Production value |
| `expose_php` | Off | On | Production value |
| `memory_limit` | 256M | 128M | Common production value; the endpoints use far less |
| `realpath_cache_size` | 4096K | 4096K | |
| `realpath_cache_ttl` | 600 | 120 | Paths never change during a run |

### php-fpm ([deploy/fpm/php-fpm.conf](deploy/fpm/php-fpm.conf))

| Setting | Value | Why |
|---|---|---|
| `pm` | `static` | Spec |
| `pm.max_children` | `2 × cores` = **30** | Spec; computed from `hw.ncpu` by `deploy/server.sh` |
| `pm.max_requests` | 0 | Default: workers are never recycled |
| `listen` | Unix socket in `bench/.runtime/` | Standard for nginx and FPM on the same host; avoids TCP and port churn |
| `listen.backlog` | 511 | php-fpm default. The kernel caps it at `kern.ipc.somaxconn` (128) |
| `log_level` | error | Matches `LOG_LEVEL` |

### nginx ([deploy/nginx/nginx.conf.template](deploy/nginx/nginx.conf.template))

The server block is Laravel's documented nginx config. Other settings:

| Setting | Value | Why |
|---|---|---|
| `worker_processes` | auto (15) | One per core |
| `worker_connections` | 4096 | Default 512 could be tight at c=100 plus upstream connections |
| `access_log` | off | Avoids disk I/O per request; FrankenPHP doesn't log access either (Octane sets `CADDY_SERVER_LOG_LEVEL=WARN` outside `local`) |
| `keepalive_requests` | 100000 | Default 1000 would make oha reconnect during a run |
| `sendfile`, `tcp_nopush` | on | Usual production values |

### Octane / FrankenPHP

Started with `php artisan octane:start --server=frankenphp --host=127.0.0.1 --port=8000 --workers=15`
(`--workers` = core count, per the spec). Everything else uses Octane's defaults, including
**`--max-requests=500`**: each worker is recycled after 500 requests, as in a stock Octane
deployment. HTTP/2 and HTTP/3 are off because they need TLS. Clients use HTTP/1.1 keep-alive,
the same as with nginx.

<a name="parity-contract"></a>
## Parity contract

The Rust app must match this app on every point:

1. **Database:** the same MySQL 8 database `bench`, the same `products` schema (the migration
   in `database/migrations/*_create_products_table.php`), and the same seed data. Seed with
   `php artisan migrate:fresh --seed --force`; don't write a separate seeder. Connect over the
   **Unix socket `/tmp/mysql.sock`**, as this app does, with the session time zone `+00:00`.
2. **Schema:** `id` bigint unsigned PK auto, `name` varchar(255), `sku` varchar(64) indexed and
   NOT unique, `price` decimal(10,2), `stock` int unsigned, `category` varchar(50) indexed,
   `description` text nullable, `created_at` and `updated_at` timestamp nullable. The seed is
   10,000 rows from Faker seed 42, all with timestamps `2025-01-01 00:00:00` (UTC).
3. **Endpoints:**
   - `GET /api/hello` → 200 `{"message":"Hello, world!"}`
   - `GET /api/products?category=<c>` → 200 with a JSON array of the first 20 products in that
     category, ordered by `id` ascending. Equivalent SQL:
     `select * from products where category = ? order by id asc limit 20`. Run the query on
     every request, with no caching.
   - `POST /api/products` → 201 with the created product (one INSERT).
4. **Validation** (422 on failure):
   - GET: `category` required, one of `electronics, books, clothing, home, sports, toys, food, health`.
   - POST: `name` required|string|max:255; `sku` required|string|max:64 (not unique);
     `price` required|numeric|min:0; `stock` required|integer|min:0; `category` required and
     one of the 8 values; `description` nullable|string|max:2000.
   - 422 body uses Laravel's format: `{"message": "...", "errors": {"field": ["..."]}}`.
5. **JSON for a product:** exactly the keys `id, name, sku, price, stock, category,
   description, created_at, updated_at` (key order isn't significant).
   - `id`, `stock`: integers.
   - `price`: a string with 2 decimals (`"49.99"`).
   - `description`: a string or `null`.
   - Timestamps: ISO-8601 UTC in Laravel's format, `2025-01-01T00:00:00.000000Z`.
   - A POST response also has all 9 keys (`description: null` if omitted).
6. **Serving:** HTTP/1.1 with keep-alive on `127.0.0.1`. No rate limiting, auth, sessions or CSRF.
7. **Benchmark:** the same `bench/run.sh` and `bench/summarize`. To add a mode,
   add a case to each function in `deploy/server.sh` (`start`, `stop`, `pids`, `pids-extra`).
   Then run `bench/run.sh <mode> http://127.0.0.1:<port>`. Results land in
   `bench/results/<mode>/`, and the summary includes them automatically. The Rust modes are described below.

## Rust modes (Laravel for Rust)

The Rust app is the companion repository [laravel-rust-api](https://github.com/RebinMA/laravel-rust-api).
`deploy/server.sh` looks for it next to this repository (`../laravel-rust-api`), or wherever `RUST_APP=...` points.
It implements the parity contract above in `src/models/product.rs`, `src/http/handlers/products.rs` and
`src/routes/api.rs`, with feature tests in `tests/products.rs` (`cargo test`).

### Exact build and run commands

```sh
# Build (once). Cargo's standard release profile; the app has no [profile.release] overrides.
cd laravel-rust-api
cargo build --release              # clean build: 52.2 s wall, 676 s CPU (cargo clean && time cargo build --release)

# Run: what deploy/server.sh rust-release start does
cd laravel-rust-api
set -a; . ../octane-fpm-rust-bench/deploy/rust/bench.env; set +a
APP_URL=http://127.0.0.1:8000 SERVER_HOST=127.0.0.1 SERVER_PORT=8000 \
    ./target/release/laravel-rust-api

# rust-release-pool: the same, plus
DB_MAX_CONNECTIONS=100
```

[deploy/rust/bench.env](deploy/rust/bench.env) holds the production settings: `APP_ENV=production`,
`APP_DEBUG=false`, `LOG_LEVEL=error`, the `bench` database over `/tmp/mysql.sock`, and in-memory cache and session.
They're exported as process environment variables, which override the Rust app's own `.env` (that file stays a
development file and only supplies `APP_KEY`). The server prints one startup line and logs nothing per request.

`APP_URL=http://127.0.0.1:<port>` is required: in production the framework's `TrustHosts` middleware returns 400 for
any host other than `APP_URL`'s.

### Database pool

- **Default: 10 connections per pool.** It's set in `ConnectionConfig::from_source` (`max_connections: 10`) in
  `laravel-rust-core-0.1.3/src/config/database.rs`, can be overridden with the `DB_MAX_CONNECTIONS` environment
  variable (read in the same file), and is documented in the framework's `docs/database.md`: "By default, each
  connection maintains a pool of up to 10 open connections."
- **`rust-release-pool`** sets `DB_MAX_CONNECTIONS=100`. MySQL's `max_connections` is 151 (`SHOW VARIABLES LIKE
  'max_connections'`), enough for the pool plus the seeding connection, so it wasn't changed.
- Other framework defaults are kept: one Tokio worker thread per core (15), and sqlx's `+00:00` session time zone.

### Measurements specific to the Rust modes

- **Memory:** the RSS of the binary's single process.
- **Startup:** from launching the binary to the first 200 from `/api/hello`. The build is done beforehand in an
  untimed `server.sh <mode> build` step, which is a no-op when the binary is up to date.
- **Deploy size:** the release binary (57 MB). It was verified to need no other files at runtime: copied into an
  empty directory with only environment variables, it served all endpoints, including validation errors and
  writes, and created no files.
- **LOC:** `wc -l` of the `.rs` files in `src/` and `database/`. Like the PHP count, this includes skeleton files.

### Response parity

`GET /api/products?category=books` bodies are byte-identical to the PHP app's once keys are sorted. Two adapters
were needed:

- Timestamps are serialized in Laravel PHP's `2025-01-01T00:00:00.000000Z` format. The framework's default is
  RFC 3339 without fractions.
- A missing or unknown `category` returns 422 via `invalid!`. The framework's `Query<T>` would return 400 for a
  required field.

The only remaining difference: a *missing* category says "The selected category is invalid." rather than "The
category field is required."

## Caveats

- Results vary by roughly ±10–15% between sessions on the same machine (see [Run-to-run variation](#run-to-run-variation)).

- Everything runs on one machine: oha, the server and MySQL share the 15 cores. This is
  equally true for every mode.
- Other software was running during the runs (for example, the idle Rust app and the Homebrew
  nginx and php-fpm services). None of them were under load.
- PHP-FPM's per-request MySQL connection is the classic FPM cost, and it's part of what's
  being measured. Octane and Rust reuse connections.
