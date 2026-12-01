#!/usr/bin/env bash
# Return to a development state: dev dependencies installed, caches cleared, tests runnable.
#
#   bench/dev.sh && php artisan test
set -euo pipefail

APP_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PHP_BIN="${PHP_BIN:-php}"
cd "$APP_ROOT"

composer install --no-interaction
"$PHP_BIN" artisan optimize:clear
