# d1-games-schema Specification

## Purpose
TBD - created by archiving change add-retro-games-catalog. Update Purpose after archive.
## Requirements
### Requirement: D1 games table exists with correct schema
The system SHALL have a D1 table named `games` with columns: `id` (PK
autoincrement), `slug` (unique text), `title` (text), `system` (text,
NOT NULL), `release_year` (integer, NOT NULL), `genre` (text, NOT NULL),
`developer` (text, nullable), `description` (text, nullable), `cover_url`
(text, nullable), `emulator` (text, nullable), `rom_path` (text, nullable),
`host_machine` (text, nullable), `created_at` (text, default
`datetime('now')`).

#### Scenario: Table creation is idempotent
- **WHEN** the migrations `001_init.sql`, `002_metadata.sql`, and `003_host_machine.sql` are applied to a fresh database
- **THEN** no error is raised on the first apply (`CREATE TABLE IF NOT EXISTS`, `IF NOT EXISTS` index guards)

#### Scenario: Slug uniqueness enforced
- **WHEN** an INSERT is attempted with a `slug` that already exists
- **THEN** D1 raises a UNIQUE constraint error

#### Scenario: Columns renamed from v1
- **WHEN** the `002_metadata.sql` migration is applied to a database that has the v1 schema
- **THEN** column `platform` is renamed to `system` and column `year` is renamed to `release_year`
- **AND** existing row data is preserved (no `DROP TABLE`)

#### Scenario: Metadata columns are nullable
- **WHEN** a row is inserted without `emulator`, `rom_path`, or `host_machine`
- **THEN** the insert succeeds and those fields default to NULL

#### Scenario: host_machine column added by v3 migration
- **WHEN** the `003_host_machine.sql` migration is applied to a database that has the v2 schema
- **THEN** the `games` table has a new `host_machine TEXT` column (nullable)
- **AND** existing row data is preserved
- **AND** existing rows have `host_machine = NULL`

### Requirement: Search indices exist on platform, year, genre, and title
The system SHALL have indices on `games(system)`, `games(release_year)`,
`games(genre)`, `games(developer)`, `games(host_machine)`, and
`games(title COLLATE NOCASE)` to support efficient filtered queries. (After
the v2 rename, the column formerly called `platform` is `system` and `year`
is `release_year`; after the v3 migration the `host_machine` index is added.
The requirement title is kept verbatim for spec-history continuity.)

#### Scenario: Indices present after all migrations
- **WHEN** all migrations are applied to a fresh D1 database
- **THEN** `PRAGMA index_list('games')` returns indices for title, system, release_year, genre, developer, and host_machine

#### Scenario: Old platform/year indices removed
- **WHEN** the `002_metadata.sql` migration is applied to a database that has the v1 indices
- **THEN** `idx_games_platform` and `idx_games_year` no longer exist (replaced by `idx_games_system` and `idx_games_release_year`)

#### Scenario: host_machine index added by v3 migration
- **WHEN** the `003_host_machine.sql` migration is applied
- **THEN** an index named `idx_games_host_machine` exists on `games(host_machine)`

### Requirement: Seed data provides at least 20 example games
The system SHALL provide a `db/seed.sql` file with at least 20 INSERT
statements covering a variety of systems, years, and genres. Every seeded
row SHALL include a value for `emulator` and for `host_machine`. At least one
row whose `system = 'Mega Drive'` SHALL include non-null values for all of
`developer`, `description`, `cover_url`, `emulator`, `rom_path`, and
`host_machine`.

#### Scenario: Seed applied to empty database
- **WHEN** `wrangler d1 execute retrogames-db --file db/seed.sql` is run on an empty database (after all migrations)
- **THEN** the `games` table contains at least 20 rows with valid, non-null required fields
- **AND** every row has a non-null `emulator` value
- **AND** every row has a non-null `host_machine` value

#### Scenario: Seed is safe to re-apply
- **WHEN** the seed is applied to a database that already contains the same rows
- **THEN** no duplicate rows are inserted (`INSERT OR IGNORE` semantics)
- **AND** trailing `UPDATE` statements ensure existing rows are backfilled with `emulator`, `rom_path`, and `host_machine` if they were missing

#### Scenario: Mega Drive exemplar row exists
- **WHEN** the seed has been applied
- **THEN** at least one row exists where `system = 'Mega Drive'` AND `emulator IS NOT NULL` AND `rom_path IS NOT NULL` AND `cover_url IS NOT NULL` AND `description IS NOT NULL` AND `developer IS NOT NULL` AND `host_machine IS NOT NULL`

