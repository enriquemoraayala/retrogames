-- Rollback for migration 004: drop the emulator index.
-- For manual ops only — not invoked by `npm run db:migrate:*`.

DROP INDEX IF EXISTS idx_games_emulator;
