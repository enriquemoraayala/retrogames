# game-search Specification

## Purpose
TBD - created by archiving change add-retro-games-catalog. Update Purpose after archive.
## Requirements
### Requirement: Search API accepts filter parameters
The system SHALL expose a `GET /api/search` endpoint that accepts optional
query parameters: `title` (partial match), `system` (exact), `year` (exact
integer, filters on the `release_year` column), `developer` (exact), `genre`
(exact), `host_machine` (exact), `page` (integer, default 1), `limit`
(integer, default 20, max 100). The response JSON SHALL NOT include the
`rom_path` field for any game.

#### Scenario: Search by title
- **WHEN** a client sends `GET /api/search?title=mario`
- **THEN** the system returns all games whose title contains "mario" (case-insensitive)
- **AND** the response JSON has shape `{ results, total, page, limit }`
- **AND** no result object contains a `rom_path` property

#### Scenario: Search by system
- **WHEN** a client sends `GET /api/search?system=SNES`
- **THEN** the system returns only games where `system = 'SNES'`

#### Scenario: Search by year
- **WHEN** a client sends `GET /api/search?year=1991`
- **THEN** the system returns only games where `release_year = 1991`

#### Scenario: Search by developer
- **WHEN** a client sends `GET /api/search?developer=Nintendo%20EAD`
- **THEN** the system returns only games where `developer = 'Nintendo EAD'`

#### Scenario: Search by genre
- **WHEN** a client sends `GET /api/search?genre=Platformer`
- **THEN** the system returns only games where `genre = 'Platformer'`

#### Scenario: Search by host machine
- **WHEN** a client sends `GET /api/search?host_machine=Steam%20Deck`
- **THEN** the system returns only games where `host_machine = 'Steam Deck'`

#### Scenario: Combined filters
- **WHEN** a client sends `GET /api/search?system=SNES&genre=RPG&host_machine=Steam%20Deck`
- **THEN** the system returns only games matching ALL supplied filters (AND logic)

#### Scenario: No results
- **WHEN** a client sends a search with no matching games
- **THEN** the system returns `{ results: [], total: 0, page: 1, limit: 20 }`
- **AND** HTTP status is 200

#### Scenario: Invalid page parameter
- **WHEN** a client sends `GET /api/search?page=abc`
- **THEN** the system responds with HTTP 400 and an error message

#### Scenario: Removed platform parameter has no effect
- **WHEN** a client sends `GET /api/search?platform=SNES` (using the removed v1 param)
- **THEN** the parameter is silently ignored (no filter applied)
- **AND** the system returns the unfiltered first page of results

### Requirement: Search results are paginated
The system SHALL paginate search results using `page` and `limit` parameters.
The response SHALL include `total` count of all matching rows.

#### Scenario: Paginated search
- **WHEN** a client sends `GET /api/search?genre=RPG&page=2&limit=5`
- **THEN** the system returns results 6–10 of all RPG games
- **AND** `total` reflects the full count of RPG games (not just this page)

