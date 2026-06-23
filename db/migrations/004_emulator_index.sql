-- Migration 004: index on emulator for catalog list-view sorting.
-- Without this index, `ORDER BY emulator` in /games?view=list&sort=emulator
-- falls back to a full table scan. Idempotent via `IF NOT EXISTS`.

CREATE INDEX IF NOT EXISTS idx_games_emulator ON games(emulator);
