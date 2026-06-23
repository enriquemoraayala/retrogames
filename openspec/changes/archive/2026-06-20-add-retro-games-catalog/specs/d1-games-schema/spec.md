## ADDED Requirements

### Requirement: D1 games table exists with correct schema
The system SHALL have a D1 table named `games` with columns: `id` (PK autoincrement),
`slug` (unique text), `title` (text), `platform` (text), `year` (integer), `genre`
(text), `developer` (text, nullable), `description` (text, nullable), `cover_url`
(text, nullable), `created_at` (text, default `datetime('now')`).

#### Scenario: Table creation is idempotent
- **WHEN** the migration `001_init.sql` is applied more than once
- **THEN** no error is raised (`CREATE TABLE IF NOT EXISTS` / `CREATE INDEX IF NOT EXISTS`)

#### Scenario: Slug uniqueness enforced
- **WHEN** an INSERT is attempted with a `slug` that already exists
- **THEN** D1 raises a UNIQUE constraint error

### Requirement: Search indices exist on platform, year, genre, and title
The system SHALL have indices on `games(platform)`, `games(year)`, `games(genre)`,
and `games(title COLLATE NOCASE)` to support efficient filtered queries.

#### Scenario: Index present after migration
- **WHEN** the migration is applied to a fresh D1 database
- **THEN** `PRAGMA index_list('games')` returns indices for title, platform, year, genre

### Requirement: Seed data provides at least 20 example games
The system SHALL provide a `db/seed.sql` file with at least 20 INSERT statements
covering a variety of platforms, years, and genres.

#### Scenario: Seed applied to empty database
- **WHEN** `wrangler d1 execute retrogames-db --file db/seed.sql` is run on an empty database
- **THEN** the `games` table contains at least 20 rows with valid, non-null required fields

#### Scenario: Seed is safe to re-apply
- **WHEN** the seed is applied to a database that already contains the same rows
- **THEN** no duplicate rows are inserted (`INSERT OR IGNORE` semantics)
