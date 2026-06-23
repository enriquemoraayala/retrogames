## MODIFIED Requirements

### Requirement: D1 games table exists with correct schema
The system SHALL have a D1 table named `games` with columns: `id` (PK autoincrement),
`slug` (unique text), `title` (text), `system` (text, NOT NULL), `release_year`
(integer, NOT NULL), `genre` (text, NOT NULL), `developer` (text, nullable),
`description` (text, nullable), `cover_url` (text, nullable), `emulator` (text,
nullable), `rom_path` (text, nullable), `created_at` (text, default `datetime('now')`).

#### Scenario: Table creation is idempotent
- **WHEN** the migrations `001_init.sql` and `002_metadata.sql` are applied more than once
- **THEN** no error is raised (`CREATE TABLE IF NOT EXISTS`, `IF NOT EXISTS` index guards, and column-existence checks before `ALTER`)

#### Scenario: Slug uniqueness enforced
- **WHEN** an INSERT is attempted with a `slug` that already exists
- **THEN** D1 raises a UNIQUE constraint error

#### Scenario: Columns renamed from v1
- **WHEN** the `002_metadata.sql` migration is applied to a database that has the v1 schema
- **THEN** column `platform` is renamed to `system` and column `year` is renamed to `release_year`
- **AND** existing row data is preserved (no `DROP TABLE`)

#### Scenario: New columns are nullable
- **WHEN** a row is inserted without `emulator` or `rom_path`
- **THEN** the insert succeeds and those fields default to NULL

### Requirement: Search indices exist on platform, year, genre, and title
The system SHALL have indices on `games(system)`, `games(release_year)`,
`games(genre)`, `games(developer)`, and `games(title COLLATE NOCASE)` to support
efficient filtered queries. (After the v2 rename, the column formerly called
`platform` is `system` and `year` is `release_year`; the requirement title is
kept verbatim for spec-history continuity and is renamed by the companion
`RENAMED Requirements` block.)

#### Scenario: Index present after migration
- **WHEN** the migration is applied to a fresh D1 database
- **THEN** `PRAGMA index_list('games')` returns indices for title, system, release_year, genre, and developer

#### Scenario: Old platform/year indices removed
- **WHEN** the `002_metadata.sql` migration is applied to a database that has the v1 indices
- **THEN** `idx_games_platform` and `idx_games_year` no longer exist (replaced by `idx_games_system` and `idx_games_release_year`)

### Requirement: Seed data provides at least 20 example games
The system SHALL provide a `db/seed.sql` file with at least 20 INSERT statements
covering a variety of systems, years, and genres. Every seeded row SHALL include a
value for `emulator`. At least one row whose `system = 'Mega Drive'` SHALL include
non-null values for all of `developer`, `description`, `cover_url`, `emulator`, and
`rom_path`.

#### Scenario: Seed applied to empty database
- **WHEN** `wrangler d1 execute retrogames-db --file db/seed.sql` is run on an empty database
- **THEN** the `games` table contains at least 20 rows with valid, non-null required fields
- **AND** every row has a non-null `emulator` value

#### Scenario: Seed is safe to re-apply
- **WHEN** the seed is applied to a database that already contains the same rows
- **THEN** no duplicate rows are inserted (`INSERT OR IGNORE` semantics)
- **AND** trailing `UPDATE` statements ensure existing rows are backfilled with `emulator`/`rom_path` if they were missing

#### Scenario: Mega Drive exemplar row exists
- **WHEN** the seed has been applied
- **THEN** at least one row exists where `system = 'Mega Drive'` AND `emulator IS NOT NULL` AND `rom_path IS NOT NULL` AND `cover_url IS NOT NULL` AND `description IS NOT NULL` AND `developer IS NOT NULL`
