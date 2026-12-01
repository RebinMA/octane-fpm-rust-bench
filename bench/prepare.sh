#!/usr/bin/env bash
# Put the app into its production benchmark state (shared by both run modes).
#
#   bench/prepare.sh
#
# Undo with bench/dev.sh (reinstalls dev dependencies and clears caches so tests run).
set -euo pipefail

APP_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PHP_BIN="${PHP_BIN:-php}"
cd "$APP_ROOT"

grep -q '^APP_ENV=production' .env || { echo ".env must have APP_ENV=production" >&2; exit 1; }
grep -q '^APP_DEBUG=false' .env || { echo ".env must have APP_DEBUG=false" >&2; exit 1; }

composer install --no-dev --optimize-autoloader --no-interaction
"$PHP_BIN" artisan optimize:clear
"$PHP_BIN" artisan config:cache
"$PHP_BIN" artisan route:cache
"$PHP_BIN" artisan event:cache
"$PHP_BIN" artisan migrate:fresh --seed --force

echo
echo "Production state ready. Effective settings:"
"$PHP_BIN" artisan about --only=environment,cache,drivers
