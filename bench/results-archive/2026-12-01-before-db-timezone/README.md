# PHP results recorded before `DB_TIMEZONE=+00:00` (first run)

These are the first full PHP-FPM and Octane runs (3 × 30 s per endpoint and concurrency). They were recorded
**before** the PHP app's MySQL connection was given `'timezone' => '+00:00'`.

That setting was added later so that the Rust app, whose sqlx driver always uses a `+00:00` session, reads the
seeded `TIMESTAMP` values as the same instants the PHP app does. Laravel folds `time_zone` into the
`SET NAMES ...` statement it already runs on each new connection, so no extra query is involved.

The PHP modes were then re-run with the final configuration. Those runs are the published results in
`bench/results/`. This set is kept so the two can be compared.

| File | Contents |
|---|---|
| `fpm/`, `octane/` | Raw oha JSON, peak RSS and `meta.json` for each run |
| `summary.md`, `summary.csv`, `summary_median.csv` | The summary as it was at the time; it also includes the Rust run, which was recorded with the final config |
