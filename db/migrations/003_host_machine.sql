-- 003_host_machine.sql
-- Adds the `host_machine` column (physical device the owner plays the game on)
-- and an index for filtering. Forward-only — SQLite's ALTER ADD COLUMN is not
-- idempotent; re-running on a migrated DB will fail with "duplicate column
-- name". Treat that error as harmless ("already applied").

ALTER TABLE games ADD COLUMN host_machine TEXT;

CREATE INDEX IF NOT EXISTS idx_games_host_machine ON games(host_machine);
