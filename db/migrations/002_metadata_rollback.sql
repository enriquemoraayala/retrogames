-- Rollback for 002_metadata.sql.
-- Reverts the v2 schema back to v1: renames system→platform and
-- release_year→year, drops the emulator and rom_path columns, and
-- restores the v1 indices.
--
-- This script is NOT auto-applied; run it manually with:
--   wrangler d1 execute retrogames-db --local --file db/migrations/002_metadata_rollback.sql
--
-- WARNING: dropping the emulator/rom_path columns is irreversible.

DROP INDEX IF EXISTS idx_games_system;
DROP INDEX IF EXISTS idx_games_release_year;
DROP INDEX IF EXISTS idx_games_developer;

ALTER TABLE games DROP COLUMN rom_path;
ALTER TABLE games DROP COLUMN emulator;

ALTER TABLE games RENAME COLUMN release_year TO year;
ALTER TABLE games RENAME COLUMN system       TO platform;

CREATE INDEX IF NOT EXISTS idx_games_platform ON games(platform);
CREATE INDEX IF NOT EXISTS idx_games_year     ON games(year);
