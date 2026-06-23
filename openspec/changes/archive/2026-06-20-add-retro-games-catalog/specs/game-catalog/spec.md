## ADDED Requirements

### Requirement: Catalog displays paginated list of games
The system SHALL display all games from the D1 `games` table in a paginated catalog.
Each page SHALL show up to 20 games. Each game card SHALL display title, platform,
year, genre, and cover image (or placeholder if none).

#### Scenario: First page loads
- **WHEN** a user navigates to `/catalog`
- **THEN** the system displays up to 20 games ordered by title ascending
- **AND** shows pagination controls (next page link if more than 20 games exist)

#### Scenario: Subsequent page loads
- **WHEN** a user navigates to `/catalog?page=2`
- **THEN** the system displays the next 20 games in the same order
- **AND** shows both previous and next page links as applicable

#### Scenario: Empty catalog
- **WHEN** the D1 database contains no games
- **THEN** the system displays an empty-state message ("No games found")
- **AND** no pagination controls are shown

### Requirement: Catalog page is server-rendered for all pages
The system SHALL render `/catalog` server-side on every request, so that pagination
via `?page=N` always reflects the current database state. The catalog endpoint MAY
set `Cache-Control` headers so that Cloudflare's edge cache serves repeated
requests without re-querying D1.

#### Scenario: All pages rendered SSR
- **WHEN** a user requests `/catalog` (with or without `?page=N`)
- **THEN** the system queries D1 at request time and returns the correct page

#### Scenario: Edge cacheability
- **WHEN** the catalog page is rendered
- **THEN** the response includes a `Cache-Control` header that allows edge caching
