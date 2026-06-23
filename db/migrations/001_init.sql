-- Retrogames v1 initial schema.
-- Idempotent: safe to re-apply.

CREATE TABLE IF NOT EXISTS games (
  id          INTEGER PRIMARY KEY AUTOINCREMENT,
  slug        TEXT    NOT NULL UNIQUE,
  title       TEXT    NOT NULL,
  platform    TEXT    NOT NULL,
  year        INTEGER NOT NULL,
  genre       TEXT    NOT NULL,
  developer   TEXT,
  description TEXT,
  cover_url   TEXT,
  created_at  TEXT    NOT NULL DEFAULT (datetime('now'))
);

-- Search indices (one per filter axis from the search API).
CREATE INDEX IF NOT EXISTS idx_games_title    ON games(title COLLATE NOCASE);
CREATE INDEX IF NOT EXISTS idx_games_platform ON games(platform);
CREATE INDEX IF NOT EXISTS idx_games_year     ON games(year);
CREATE INDEX IF NOT EXISTS idx_games_genre    ON games(genre);
