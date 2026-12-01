# Build spec: Laravel PHP benchmark app (MySQL)

## Goal

Build a small Laravel (PHP) API app for a fair performance benchmark against a Laravel Rust app that will be built later with the same behaviour. Keep the app minimal and idiomatic. Use normal Laravel features (Eloquent, Form Requests, migrations, seeders). Do not use hand-tuned shortcuts that an ordinary Laravel developer wouldn't write. The point is to measure a typical Laravel app, not to rig the result.

Also produce a benchmark script that runs the load tests and saves the results.

## Environment

- macOS on Apple Silicon. Run everything natively, not in Docker, because Docker on macOS adds overhead that the Rust binary won't have.
- Use the latest stable PHP and the latest stable Laravel. Write the exact versions in the README.
- MySQL 8.x running locally. Database name `bench`, with the credentials taken from `.env`.
- Load tool: `oha` (install it with `brew install oha` if it's missing).

## Database

Migration for a `products` table:

| column      | type                     | notes          |
|-------------|--------------------------|----------------|
| id          | bigint unsigned, PK, auto|                |
| name        | varchar(255)             |                |
| sku         | varchar(64)              | indexed, NOT unique |
| price       | decimal(10,2)            |                |
| stock       | unsigned int             |                |
| category    | varchar(50)              | indexed        |
| description | text, nullable           |                |
| created_at / updated_at | timestamps   |                |

Seeder: 10,000 products. Use a fixed Faker seed (`fake()->seed(42)`) so the data is identical on every run. `category` is one of: `electronics, books, clothing, home, sports, toys, food, health`.

## Endpoints

Use stateless API routes in `routes/api.php` (run `php artisan install:api` if needed). No auth, no sessions, no CSRF. Make sure no rate limiting or throttle middleware applies to these routes, or the benchmark will hit 429 errors.

### 1. `GET /api/hello`
Measures raw framework overhead.

```json
{"message": "Hello, world!"}
```

### 2. `GET /api/products?category=books`
A database read through Eloquent. `category` is required and must be one of the 8 values; otherwise return 422.

```php
Product::where('category', $category)->orderBy('id')->limit(20)->get();
```

Response: a JSON array of 20 objects with exactly these keys:
`id, name, sku, price, stock, category, description, created_at, updated_at`.
`price` is a string with 2 decimals (for example `"19.99"`), and timestamps are ISO-8601. Don't use API Resources. Return the collection directly. Don't cache the query.

### 3. `POST /api/products`
Validation plus a write. Use a Form Request with these rules:

- `name`: required, string, max:255
- `sku`: required, string, max:64 (not unique, so the load test can send the same body every time)
- `price`: required, numeric, min:0
- `stock`: required, integer, min:0
- `category`: required, in the 8 categories
- `description`: nullable, string, max:2000

On success, create the product with Eloquent and return 201 with the created product, using the same key set as above. On failure, return Laravel's standard 422 JSON.

Benchmark body:
```json
{"name":"Bench Product","sku":"BENCH-001","price":"49.99","stock":10,"category":"books","description":"Created by the load test."}
```

## Tests

Pest or PHPUnit feature tests for each endpoint: a success case, a validation-failure case for endpoints 2 and 3, and a check of the response shape (keys and types). All tests must pass.

## Production settings (required for both run modes)

- `APP_ENV=production`, `APP_DEBUG=false`, `LOG_LEVEL=error`
- `composer install --no-dev --optimize-autoloader`
- `php artisan config:cache && php artisan route:cache && php artisan event:cache`
- OPcache enabled with `opcache.validate_timestamps=0`. Document the exact `php.ini` values used.
- `CACHE_STORE=array`, `SESSION_DRIVER=array`, `QUEUE_CONNECTION=sync`

## Two run modes

1. **PHP-FPM + nginx** (classic Laravel hosting), via Homebrew. Set `pm = static` with `pm.max_children` equal to 2× the CPU core count. Document the nginx and FPM configs in the repo under `deploy/`.
2. **Laravel Octane with FrankenPHP.** `composer require laravel/octane`, `php artisan octane:install --server=frankenphp`, and run with `--workers` equal to the CPU core count.

Both modes serve on `127.0.0.1`: FPM on port 8080, Octane on port 8000.

## Benchmark script: `bench/run.sh <mode> <base_url>`

For each endpoint, at concurrency **10, 50 and 100**:

1. Warm up for 10 seconds (results discarded).
2. Run for 30 seconds, 3 times. Save each run's JSON output (`oha --json` or `--output-format json`) to `bench/results/<mode>/<endpoint>-c<concurrency>-run<n>.json`.
3. While each run is going, sample the total memory (RSS) of the server processes every second (all php-fpm workers or all FrankenPHP processes) and record the peak.
4. Before each POST run, reset the table with `php artisan migrate:fresh --seed --force` so every run starts from the same 10,000 rows.

Also record:
- **Startup time:** time from starting the server until the first `200` from `/api/hello`.
- **Deploy size:** `du -sh` of the app directory including `vendor/` (excluding `bench/results`).
- **App code size:** lines of code in `app/`, `routes/`, `database/` (use `cloc` if available, otherwise `wc -l`).

## Summary script: `bench/summarize` (PHP or Python, your choice)

Reads all result files and writes `bench/results/summary.csv` with these columns:
`mode, endpoint, concurrency, run, requests_per_sec, p50_ms, p99_ms, success_rate, peak_rss_mb`.
Plus a second table with the median of the 3 runs for each mode, endpoint and concurrency. Any run with a success rate under 100% must be flagged clearly, not hidden.

## README

- Machine specs (`sysctl -n machdep.cpu.brand_string`, core count, RAM), and the macOS, PHP, Laravel, MySQL and oha versions
- Exact steps to set up, seed, start each mode and run the benchmark
- Every non-default config value and why it was chosen

## Parity contract (for the Rust version later)

The Rust app must use the same MySQL database, the same schema and seed data, the same three endpoints, the same validation rules, the same JSON keys and formats, and the same benchmark script. Keep this section in the README so the Rust build can follow it.

## Out of scope

No frontend, no auth, no Redis, no queues, no Docker, no query caching, no raw-SQL rewrites of the Eloquent calls.
