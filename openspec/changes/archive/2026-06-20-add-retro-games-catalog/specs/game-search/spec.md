## ADDED Requirements

### Requirement: Search API accepts filter parameters
The system SHALL expose a `GET /api/search` endpoint that accepts optional query
parameters: `title` (partial match), `platform` (exact), `year` (exact integer),
`genre` (exact), `page` (integer, default 1), `limit` (integer, default 20, max 100).

#### Scenario: Search by title
- **WHEN** a client sends `GET /api/search?title=mario`
- **THEN** the system returns all games whose title contains "mario" (case-insensitive)
- **AND** the response JSON has shape `{ results, total, page, limit }`

#### Scenario: Search by platform
- **WHEN** a client sends `GET /api/search?platform=SNES`
- **THEN** the system returns only games where `platform = 'SNES'`

#### Scenario: Search by year
- **WHEN** a client sends `GET /api/search?year=1991`
- **THEN** the system returns only games where `year = 1991`

#### Scenario: Search by genre
- **WHEN** a client sends `GET /api/search?genre=Platformer`
- **THEN** the system returns only games where `genre = 'Platformer'`

#### Scenario: Combined filters
- **WHEN** a client sends `GET /api/search?platform=SNES&genre=RPG`
- **THEN** the system returns only games matching ALL supplied filters (AND logic)

#### Scenario: No results
- **WHEN** a client sends a search with no matching games
- **THEN** the system returns `{ results: [], total: 0, page: 1, limit: 20 }`
- **AND** HTTP status is 200

#### Scenario: Invalid page parameter
- **WHEN** a client sends `GET /api/search?page=abc`
- **THEN** the system responds with HTTP 400 and an error message

### Requirement: Search results are paginated
The system SHALL paginate search results using `page` and `limit` parameters.
The response SHALL include `total` count of all matching rows.

#### Scenario: Paginated search
- **WHEN** a client sends `GET /api/search?genre=RPG&page=2&limit=5`
- **THEN** the system returns results 6–10 of all RPG games
- **AND** `total` reflects the full count of RPG games (not just this page)
