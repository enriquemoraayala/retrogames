## MODIFIED Requirements

### Requirement: Catalog displays paginated list of games
The system SHALL display all games from the D1 `games` table in a paginated
catalog served at `/games` (renamed from `/catalog`). Each page SHALL show up
to 20 games. Each game card SHALL display title, system, release year, genre,
and cover image (or placeholder if none).

#### Scenario: First page loads
- **WHEN** an authenticated user navigates to `/games`
- **THEN** the system displays up to 20 games ordered by title ascending
- **AND** shows pagination controls (next page link if more than 20 games exist)
- **AND** each card shows the `system` field

#### Scenario: Subsequent page loads
- **WHEN** an authenticated user navigates to `/games?page=2`
- **THEN** the system displays the next 20 games in the same order
- **AND** shows both previous and next page links as applicable

#### Scenario: Empty catalog
- **WHEN** the D1 database contains no games
- **THEN** the system displays an empty-state message ("No games found")
- **AND** no pagination controls are shown

#### Scenario: Legacy /catalog redirects to /games
- **WHEN** an authenticated user navigates to `/catalog` or `/catalog?page=3`
- **THEN** the system responds with HTTP 301 to `/games` or `/games?page=3` respectively (querystring preserved)

#### Scenario: Card links point to the new detail URL
- **WHEN** the catalog renders a card for a game with slug `sonic-the-hedgehog-2`
- **THEN** the card's primary link `href` is `/games/sonic-the-hedgehog-2` (unchanged from before)

### Requirement: Catalog page is server-rendered for all pages
The system SHALL render `/games` server-side on every request, so that
pagination via `?page=N` always reflects the current database state. The
catalog endpoint MAY set `Cache-Control` headers so that Cloudflare's edge
cache serves repeated requests without re-querying D1.

#### Scenario: All pages rendered SSR
- **WHEN** an authenticated user requests `/games` (with or without `?page=N`)
- **THEN** the system queries D1 at request time and returns the correct page

#### Scenario: Edge cacheability
- **WHEN** the catalog page is rendered
- **THEN** the response includes a `Cache-Control` header that allows edge caching
