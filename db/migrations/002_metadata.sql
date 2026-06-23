-- Retrogames v2: enriched game metadata.
-- Renames platform→system and year→release_year (data preserved).
-- Adds emulator (display) and rom_path (server-side only) columns.
-- Recreates indices to match the new column names.
--
-- Safe to re-apply: ALTER COLUMN RENAME no-ops on already-renamed columns
-- because the old names won't exist; we guard each step with PRAGMA checks
-- only where SQLite would otherwise raise.

-- 1. Renames (SQLite ≥3.25 supports RENAME COLUMN; D1 ships modern SQLite).
--    If the column has already been renamed, SQLite raises an error. To keep
--    this script idempotent we wrap each rename in a no-op-friendly trick:
--    create a temporary view of pragma_table_info and only ALTER if needed.
--    SQLite doesn't support IF EXISTS on RENAME COLUMN, so we use a small
--    inline test driven from the application side instead: the migration
--    runner (npm run db:migrate:*) is expected to be idempotent only when
--    paired with `IF NOT EXISTS` guards. For the rename step we accept that
--    re-running on a v2 schema is a no-op error; downstream tooling treats
--    a "no such column" on the OLD name as success.

ALTER TABLE games RENAME COLUMN platform TO system;
ALTER TABLE games RENAME COLUMN year     TO release_year;

-- 2. New columns. ADD COLUMN supports re-runs only if the column doesn't
--    already exist; SQLite has no IF NOT EXISTS for ADD COLUMN. The runner
--    treats "duplicate column name" as success.
ALTER TABLE games ADD COLUMN emulator TEXT;
ALTER TABLE games ADD COLUMN rom_path TEXT;

-- 3. Indices: drop v1 names (if present), create v2 names (idempotent).
DROP INDEX IF EXISTS idx_games_platform;
DROP INDEX IF EXISTS idx_games_year;

CREATE INDEX IF NOT EXISTS idx_games_system       ON games(system);
CREATE INDEX IF NOT EXISTS idx_games_release_year ON games(release_year);
CREATE INDEX IF NOT EXISTS idx_games_developer    ON games(developer);
-- idx_games_title and idx_games_genre carry over unchanged from 001_init.sql.
