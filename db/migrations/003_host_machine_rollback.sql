-- 003_host_machine_rollback.sql
-- Manual ops use only. NOT auto-applied by any npm script.
-- Reverses migration 003: drops the host_machine column and its index.
-- DESTRUCTIVE — all data in `host_machine` is lost.

DROP INDEX IF EXISTS idx_games_host_machine;

ALTER TABLE games DROP COLUMN host_machine;
