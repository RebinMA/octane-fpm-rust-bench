# Benchmark summary

success_rate is % of requests that got the expected status (200, or 201 for POST). Latencies in ms, RSS in MB.

## Median of runs

| mode | endpoint | concurrency | runs | requests_per_sec | p50_ms | p99_ms | success_rate | peak_rss_mb | flag |
|---|---|---|---|---|---|---|---|---|---|
| fpm | hello | 10 | 3 | 9888.5 | 1.002 | 1.303 | 100.000 | 640.3 |  |
| fpm | hello | 50 | 3 | 12898.1 | 3.277 | 19.919 | 100.000 | 640.5 |  |
| fpm | hello | 100 | 3 | 13356.8 | 6.861 | 26.836 | 100.000 | 640.5 |  |
| fpm | products-get | 10 | 3 | 3544.3 | 2.787 | 3.557 | 100.000 | 781.4 |  |
| fpm | products-get | 50 | 3 | 4422.7 | 10.992 | 20.353 | 100.000 | 781.4 |  |
| fpm | products-get | 100 | 3 | 4389.4 | 22.306 | 33.640 | 100.000 | 781.4 |  |
| fpm | products-post | 10 | 3 | 3962.0 | 2.494 | 3.202 | 100.000 | 803.9 |  |
| fpm | products-post | 50 | 3 | 5412.2 | 9.081 | 13.180 | 100.000 | 803.9 |  |
| fpm | products-post | 100 | 3 | 5324.1 | 18.377 | 26.013 | 100.000 | 803.9 |  |
| octane | hello | 10 | 3 | 18572.1 | 0.528 | 0.824 | 100.000 | 184.7 |  |
| octane | hello | 50 | 3 | 24479.7 | 1.887 | 4.701 | 100.000 | 188.4 |  |
| octane | hello | 100 | 3 | 25064.7 | 3.789 | 8.100 | 100.000 | 188.6 |  |
| octane | products-get | 10 | 3 | 5103.7 | 1.926 | 2.643 | 100.000 | 234.2 |  |
| octane | products-get | 50 | 3 | 5837.0 | 8.458 | 12.280 | 100.000 | 259.5 |  |
| octane | products-get | 100 | 3 | 5819.9 | 16.979 | 21.921 | 100.000 | 263.6 |  |
| octane | products-post | 10 | 3 | 7212.7 | 1.330 | 1.914 | 100.000 | 263.9 |  |
| octane | products-post | 50 | 3 | 7918.1 | 5.168 | 24.309 | 100.000 | 263.9 |  |
| octane | products-post | 100 | 3 | 8033.1 | 10.093 | 48.406 | 100.000 | 264.0 |  |
| rust-release | hello | 10 | 3 | 84440.3 | 0.114 | 0.187 | 100.000 | 31.9 |  |
| rust-release | hello | 50 | 3 | 148682.2 | 0.327 | 0.579 | 100.000 | 39.1 |  |
| rust-release | hello | 100 | 3 | 156020.1 | 0.622 | 1.247 | 100.000 | 42.8 |  |
| rust-release | products-get | 10 | 3 | 31583.2 | 0.274 | 0.582 | 100.000 | 54.5 |  |
| rust-release | products-get | 50 | 3 | 29935.9 | 1.256 | 23.227 | 100.000 | 57.0 |  |
| rust-release | products-get | 100 | 3 | 30072.8 | 2.538 | 26.049 | 100.000 | 81.6 |  |
| rust-release | products-post | 10 | 3 | 13157.4 | 0.522 | 4.979 | 100.000 | 81.4 |  |
| rust-release | products-post | 50 | 3 | 15142.1 | 2.363 | 24.089 | 100.000 | 79.6 |  |
| rust-release | products-post | 100 | 3 | 16151.1 | 4.804 | 54.373 | 100.000 | 79.7 |  |
| rust-release-pool | hello | 10 | 3 | 85035.5 | 0.114 | 0.182 | 100.000 | 31.6 |  |
| rust-release-pool | hello | 50 | 3 | 147827.4 | 0.329 | 0.604 | 100.000 | 39.0 |  |
| rust-release-pool | hello | 100 | 3 | 154611.0 | 0.625 | 1.300 | 100.000 | 43.3 |  |
| rust-release-pool | products-get | 10 | 3 | 33586.6 | 0.266 | 0.420 | 100.000 | 53.2 |  |
| rust-release-pool | products-get | 50 | 3 | 29557.4 | 0.997 | 30.067 | 100.000 | 64.7 |  |
| rust-release-pool | products-get | 100 | 3 | 29167.4 | 2.044 | 31.108 | 100.000 | 72.3 |  |
| rust-release-pool | products-post | 10 | 3 | 18511.9 | 0.473 | 1.797 | 100.000 | 73.1 |  |
| rust-release-pool | products-post | 50 | 3 | 21609.7 | 1.496 | 8.792 | 100.000 | 74.0 |  |
| rust-release-pool | products-post | 100 | 3 | 22720.3 | 3.287 | 21.325 | 100.000 | 74.8 |  |

## Per-mode facts

| mode | startup_ms | deploy_size | app_loc | db_pool | clean_build_s | runtime |
|---|---|---|---|---|---|---|
| fpm | 161 | 268M | 571 |  |  | PHP 8.6.0 (fpm-fcgi) (built: Nov 24 2026 11:12:27) (NTS clang 17.0.0) |
| octane | 412 | 268M | 571 |  |  | FrankenPHP v1.14.0 PHP 8.6.0 Caddy v2.11.9 h1:bhZtcRKQOq0fuLvEgCdPYvUxXyGn9kzjG4lh2332DTE= |
| rust-release | 629 | 57M | 430 | 10 | 52.22 | release binary (cargo build --release), DB pool 10, laravel-rust 0.1.3, rustc 1.100.1 (20ddd0171 2026-11-25) |
| rust-release-pool | 890 | 57M | 430 | 100 | 52.22 | release binary (cargo build --release), DB pool 100, laravel-rust 0.1.3, rustc 1.100.1 (20ddd0171 2026-11-25) |

## All runs

| mode | endpoint | concurrency | run | requests_per_sec | p50_ms | p99_ms | success_rate | peak_rss_mb | flag |
|---|---|---|---|---|---|---|---|---|---|
| fpm | hello | 10 | 1 | 9888.5 | 1.002 | 1.358 | 100.000 | 640.3 |  |
| fpm | hello | 10 | 2 | 9913.5 | 1.000 | 1.303 | 100.000 | 640.3 |  |
| fpm | hello | 10 | 3 | 9862.0 | 1.006 | 1.286 | 100.000 | 640.3 |  |
| fpm | hello | 50 | 1 | 13274.6 | 3.243 | 18.640 | 100.000 | 640.3 |  |
| fpm | hello | 50 | 2 | 12446.1 | 3.305 | 19.919 | 100.000 | 640.5 |  |
| fpm | hello | 50 | 3 | 12898.1 | 3.277 | 20.441 | 100.000 | 640.5 |  |
| fpm | hello | 100 | 1 | 13305.2 | 6.861 | 26.836 | 100.000 | 640.5 |  |
| fpm | hello | 100 | 2 | 13507.9 | 6.803 | 26.066 | 100.000 | 640.5 |  |
| fpm | hello | 100 | 3 | 13356.8 | 6.887 | 27.369 | 100.000 | 640.5 |  |
| fpm | products-get | 10 | 1 | 3543.5 | 2.787 | 3.558 | 100.000 | 781.4 |  |
| fpm | products-get | 10 | 2 | 3544.3 | 2.789 | 3.557 | 100.000 | 781.4 |  |
| fpm | products-get | 10 | 3 | 3544.6 | 2.787 | 3.551 | 100.000 | 781.4 |  |
| fpm | products-get | 50 | 1 | 4422.7 | 10.945 | 20.593 | 100.000 | 781.4 |  |
| fpm | products-get | 50 | 2 | 4424.2 | 10.992 | 20.287 | 100.000 | 781.4 |  |
| fpm | products-get | 50 | 3 | 4394.4 | 11.076 | 20.353 | 100.000 | 781.4 |  |
| fpm | products-get | 100 | 1 | 4281.5 | 22.778 | 35.119 | 100.000 | 781.4 |  |
| fpm | products-get | 100 | 2 | 4389.4 | 22.306 | 33.098 | 100.000 | 781.4 |  |
| fpm | products-get | 100 | 3 | 4415.7 | 22.099 | 33.640 | 100.000 | 782.5 |  |
| fpm | products-post | 10 | 1 | 3962.0 | 2.493 | 3.203 | 100.000 | 803.9 |  |
| fpm | products-post | 10 | 2 | 3950.9 | 2.504 | 3.202 | 100.000 | 803.9 |  |
| fpm | products-post | 10 | 3 | 3966.7 | 2.494 | 3.179 | 100.000 | 803.9 |  |
| fpm | products-post | 50 | 1 | 5415.8 | 9.121 | 12.594 | 100.000 | 803.9 |  |
| fpm | products-post | 50 | 2 | 5301.8 | 9.039 | 17.407 | 100.000 | 803.9 |  |
| fpm | products-post | 50 | 3 | 5412.2 | 9.081 | 13.180 | 100.000 | 803.9 |  |
| fpm | products-post | 100 | 1 | 5324.1 | 18.377 | 26.013 | 100.000 | 803.9 |  |
| fpm | products-post | 100 | 2 | 5334.5 | 18.428 | 24.606 | 100.000 | 803.9 |  |
| fpm | products-post | 100 | 3 | 5278.5 | 17.814 | 26.418 | 100.000 | 803.9 |  |
| octane | hello | 10 | 1 | 18795.9 | 0.522 | 0.816 | 100.000 | 185.7 |  |
| octane | hello | 10 | 2 | 18572.1 | 0.528 | 0.824 | 100.000 | 184.2 |  |
| octane | hello | 10 | 3 | 18542.9 | 0.528 | 0.841 | 100.000 | 184.7 |  |
| octane | hello | 50 | 1 | 24637.7 | 1.874 | 4.701 | 100.000 | 187.1 |  |
| octane | hello | 50 | 2 | 24479.7 | 1.887 | 4.618 | 100.000 | 188.4 |  |
| octane | hello | 50 | 3 | 24293.5 | 1.893 | 4.746 | 100.000 | 188.4 |  |
| octane | hello | 100 | 1 | 24170.0 | 3.914 | 9.117 | 100.000 | 188.6 |  |
| octane | hello | 100 | 2 | 25064.7 | 3.789 | 8.015 | 100.000 | 188.6 |  |
| octane | hello | 100 | 3 | 25080.9 | 3.773 | 8.100 | 100.000 | 188.6 |  |
| octane | products-get | 10 | 1 | 5099.3 | 1.925 | 2.671 | 100.000 | 234.1 |  |
| octane | products-get | 10 | 2 | 5106.2 | 1.926 | 2.643 | 100.000 | 234.2 |  |
| octane | products-get | 10 | 3 | 5103.7 | 1.927 | 2.636 | 100.000 | 238.3 |  |
| octane | products-get | 50 | 1 | 5869.1 | 8.418 | 12.187 | 100.000 | 255.4 |  |
| octane | products-get | 50 | 2 | 5831.6 | 8.458 | 12.280 | 100.000 | 259.5 |  |
| octane | products-get | 50 | 3 | 5837.0 | 8.476 | 12.332 | 100.000 | 263.6 |  |
| octane | products-get | 100 | 1 | 5813.9 | 16.979 | 22.053 | 100.000 | 263.6 |  |
| octane | products-get | 100 | 2 | 5819.9 | 17.054 | 21.921 | 100.000 | 263.6 |  |
| octane | products-get | 100 | 3 | 5832.6 | 16.959 | 21.918 | 100.000 | 263.9 |  |
| octane | products-post | 10 | 1 | 7443.0 | 1.321 | 1.838 | 100.000 | 263.9 |  |
| octane | products-post | 10 | 2 | 7212.7 | 1.330 | 1.914 | 100.000 | 263.9 |  |
| octane | products-post | 10 | 3 | 6445.0 | 1.356 | 7.613 | 100.000 | 264.0 |  |
| octane | products-post | 50 | 1 | 8806.8 | 5.226 | 13.113 | 100.000 | 263.9 |  |
| octane | products-post | 50 | 2 | 7601.4 | 5.168 | 24.513 | 100.000 | 263.9 |  |
| octane | products-post | 50 | 3 | 7918.1 | 4.949 | 24.309 | 100.000 | 264.0 |  |
| octane | products-post | 100 | 1 | 8034.9 | 10.018 | 47.603 | 100.000 | 264.0 |  |
| octane | products-post | 100 | 2 | 8033.1 | 10.131 | 48.406 | 100.000 | 264.0 |  |
| octane | products-post | 100 | 3 | 7640.2 | 10.093 | 64.714 | 100.000 | 264.0 |  |
| rust-release | hello | 10 | 1 | 85262.4 | 0.113 | 0.183 | 100.000 | 31.7 |  |
| rust-release | hello | 10 | 2 | 84440.3 | 0.114 | 0.187 | 100.000 | 31.9 |  |
| rust-release | hello | 10 | 3 | 82625.3 | 0.116 | 0.202 | 100.000 | 32.2 |  |
| rust-release | hello | 50 | 1 | 148280.5 | 0.329 | 0.578 | 100.000 | 38.9 |  |
| rust-release | hello | 50 | 2 | 148682.2 | 0.327 | 0.582 | 100.000 | 39.1 |  |
| rust-release | hello | 50 | 3 | 149934.9 | 0.324 | 0.579 | 100.000 | 39.2 |  |
| rust-release | hello | 100 | 1 | 156020.1 | 0.622 | 1.247 | 100.000 | 42.6 |  |
| rust-release | hello | 100 | 2 | 157306.1 | 0.621 | 1.193 | 100.000 | 42.8 |  |
| rust-release | hello | 100 | 3 | 155455.5 | 0.623 | 1.263 | 100.000 | 43.0 |  |
| rust-release | products-get | 10 | 1 | 32695.8 | 0.270 | 0.464 | 100.000 | 53.7 |  |
| rust-release | products-get | 10 | 2 | 31583.2 | 0.274 | 0.582 | 100.000 | 54.5 |  |
| rust-release | products-get | 10 | 3 | 31319.5 | 0.275 | 0.585 | 100.000 | 55.3 |  |
| rust-release | products-get | 50 | 1 | 30497.1 | 1.252 | 20.813 | 100.000 | 62.5 |  |
| rust-release | products-get | 50 | 2 | 29441.2 | 1.259 | 24.461 | 100.000 | 56.3 |  |
| rust-release | products-get | 50 | 3 | 29935.9 | 1.256 | 23.227 | 100.000 | 57.0 |  |
| rust-release | products-get | 100 | 1 | 28854.6 | 2.597 | 25.504 | 100.000 | 78.8 |  |
| rust-release | products-get | 100 | 2 | 30193.5 | 2.538 | 26.294 | 100.000 | 81.6 |  |
| rust-release | products-get | 100 | 3 | 30072.8 | 2.535 | 26.049 | 100.000 | 82.5 |  |
| rust-release | products-post | 10 | 1 | 12700.0 | 0.528 | 4.979 | 100.000 | 82.2 |  |
| rust-release | products-post | 10 | 2 | 13157.4 | 0.518 | 7.176 | 100.000 | 81.4 |  |
| rust-release | products-post | 10 | 3 | 13730.2 | 0.522 | 4.510 | 100.000 | 81.4 |  |
| rust-release | products-post | 50 | 1 | 16680.0 | 2.326 | 24.089 | 100.000 | 82.1 |  |
| rust-release | products-post | 50 | 2 | 14210.1 | 2.363 | 24.070 | 100.000 | 79.6 |  |
| rust-release | products-post | 50 | 3 | 15142.1 | 2.392 | 24.280 | 100.000 | 73.7 |  |
| rust-release | products-post | 100 | 1 | 16151.1 | 4.804 | 54.373 | 100.000 | 78.9 |  |
| rust-release | products-post | 100 | 2 | 12390.7 | 4.853 | 56.941 | 100.000 | 79.7 |  |
| rust-release | products-post | 100 | 3 | 16834.2 | 4.729 | 46.230 | 100.000 | 80.0 |  |
| rust-release-pool | hello | 10 | 1 | 85263.0 | 0.114 | 0.181 | 100.000 | 31.3 |  |
| rust-release-pool | hello | 10 | 2 | 82750.8 | 0.116 | 0.196 | 100.000 | 31.6 |  |
| rust-release-pool | hello | 10 | 3 | 85035.5 | 0.114 | 0.182 | 100.000 | 31.7 |  |
| rust-release-pool | hello | 50 | 1 | 147429.6 | 0.329 | 0.604 | 100.000 | 38.7 |  |
| rust-release-pool | hello | 50 | 2 | 147827.4 | 0.328 | 0.607 | 100.000 | 39.0 |  |
| rust-release-pool | hello | 50 | 3 | 147981.6 | 0.329 | 0.582 | 100.000 | 39.2 |  |
| rust-release-pool | hello | 100 | 1 | 155530.4 | 0.626 | 1.233 | 100.000 | 42.8 |  |
| rust-release-pool | hello | 100 | 2 | 153947.4 | 0.625 | 1.327 | 100.000 | 43.3 |  |
| rust-release-pool | hello | 100 | 3 | 154611.0 | 0.625 | 1.300 | 100.000 | 43.4 |  |
| rust-release-pool | products-get | 10 | 1 | 34318.5 | 0.266 | 0.414 | 100.000 | 52.8 |  |
| rust-release-pool | products-get | 10 | 2 | 33586.6 | 0.266 | 0.423 | 100.000 | 53.2 |  |
| rust-release-pool | products-get | 10 | 3 | 33280.4 | 0.267 | 0.420 | 100.000 | 53.9 |  |
| rust-release-pool | products-get | 50 | 1 | 30366.7 | 0.997 | 27.408 | 100.000 | 63.3 |  |
| rust-release-pool | products-get | 50 | 2 | 29557.4 | 0.952 | 30.067 | 100.000 | 64.7 |  |
| rust-release-pool | products-get | 50 | 3 | 29116.0 | 1.054 | 30.714 | 100.000 | 65.1 |  |
| rust-release-pool | products-get | 100 | 1 | 28947.3 | 2.044 | 31.065 | 100.000 | 71.3 |  |
| rust-release-pool | products-get | 100 | 2 | 29171.3 | 2.083 | 31.108 | 100.000 | 72.3 |  |
| rust-release-pool | products-get | 100 | 3 | 29167.4 | 1.978 | 31.284 | 100.000 | 72.8 |  |
| rust-release-pool | products-post | 10 | 1 | 19893.0 | 0.467 | 0.760 | 100.000 | 73.1 |  |
| rust-release-pool | products-post | 10 | 2 | 18511.9 | 0.473 | 1.797 | 100.000 | 73.1 |  |
| rust-release-pool | products-post | 10 | 3 | 12688.2 | 0.514 | 7.453 | 100.000 | 73.1 |  |
| rust-release-pool | products-post | 50 | 1 | 23315.6 | 1.492 | 8.625 | 100.000 | 74.0 |  |
| rust-release-pool | products-post | 50 | 2 | 21609.7 | 1.496 | 9.337 | 100.000 | 74.0 |  |
| rust-release-pool | products-post | 50 | 3 | 21217.5 | 1.595 | 8.792 | 100.000 | 74.0 |  |
| rust-release-pool | products-post | 100 | 1 | 19715.4 | 3.278 | 17.413 | 100.000 | 74.5 |  |
| rust-release-pool | products-post | 100 | 2 | 23061.0 | 3.287 | 21.811 | 100.000 | 74.8 |  |
| rust-release-pool | products-post | 100 | 3 | 22720.3 | 3.299 | 21.325 | 100.000 | 74.9 |  |
