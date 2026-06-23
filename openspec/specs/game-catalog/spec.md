# game-catalog Specification

## Purpose
TBD - created by archiving change add-retro-games-catalog. Update Purpose after archive.
## Requirements
### Requirement: Catalog displays paginated list of games
The system SHALL display all games from the D1 `games` table in a paginated
catalog served at `/games`. Each page SHALL show up to 20 games. The catalog
SHALL honor optional filter parameters `system`, `genre`, and `year` from the
querystring; when supplied, results are restricted with AND semantics to rows
matching every supplied filter (exact equality for `system` and `genre`,
integer equality for `release_year`). The default ordering is `system` ascending
(case-insensitive) then `title` ascending (case-insensitive). Grid view cards
SHALL display title, system, release year, genre, and cover image (or
placeholder if none).

#### Scenario: First page loads with default ordering
- **WHEN** an authenticated user navigates to `/games`
- **THEN** the system displays up to 20 games ordered by `system COLLATE NOCASE ASC, title COLLATE NOCASE ASC`
- **AND** shows pagination controls (next page link if more than 20 matching games exist)
- **AND** each grid card shows the `system` field

#### Scenario: Subsequent page loads preserve ordering
- **WHEN** an authenticated user navigates to `/games?page=2`
- **THEN** the system displays the next 20 games in the same `system, title` order

#### Scenario: Filter parameters narrow the result set
- **WHEN** an authenticated user navigates to `/games?system=Mega%20Drive`
- **THEN** the catalog only contains games whose `system = 'Mega Drive'`
- **AND** pagination `total` reflects the filtered count

#### Scenario: Combined filters apply AND semantics
- **WHEN** an authenticated user navigates to `/games?system=SNES&genre=RPG&year=1991`
- **THEN** the catalog only contains games where `system = 'SNES'` AND `genre = 'RPG'` AND `release_year = 1991`

#### Scenario: Empty catalog
- **WHEN** the D1 database contains no games (or no rows match the active filters)
- **THEN** the system displays an empty-state message (e.g. "No games found")
- **AND** no pagination controls are shown

#### Scenario: Legacy /catalog redirects to /games
- **WHEN** an authenticated user navigates to `/catalog` or `/catalog?page=3`
- **THEN** the system responds with HTTP 301 to `/games` or `/games?page=3` respectively (querystring preserved)

#### Scenario: Card links point to the detail URL
- **WHEN** the catalog renders a card for a game with slug `sonic-the-hedgehog-2`
- **THEN** the card's primary link `href` is `/games/sonic-the-hedgehog-2`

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

### Requirement: Catalog provides dropdown filters populated from DISTINCT values
The system SHALL render three filter dropdowns on `/games` for `system`,
`genre`, and `release_year`. The options for each dropdown SHALL be populated
from the live D1 data via `SELECT DISTINCT <column> FROM games` (excluding
NULLs). `system` and `genre` options SHALL be sorted ascending case-insensitive;
`release_year` options SHALL be sorted descending (newest first). Each dropdown
SHALL include a leading option labelled "Todos" whose value is the empty string
and means "do not filter by this column". The three filters are combinable via
AND semantics on the catalog query.

#### Scenario: Dropdowns reflect actual data
- **WHEN** the catalog renders and the database contains games with `system` values { "SNES", "Mega Drive", "Game Boy" }
- **THEN** the `system` dropdown contains exactly four options: "Todos", "Game Boy", "Mega Drive", "SNES" (sorted ascending case-insensitive)
- **AND** the `system` dropdown does NOT contain any value not present in the games table

#### Scenario: Year dropdown is sorted newest first
- **WHEN** the catalog renders and the database contains games with `release_year` values { 1989, 1991, 1996 }
- **THEN** the `year` dropdown options in order are: "Todos", "1996", "1991", "1989"

#### Scenario: Todos option does not filter
- **WHEN** an authenticated user submits the filter form with all three selects set to "Todos"
- **THEN** the resulting URL has no `system`, `genre`, or `year` parameters (or they are empty strings)
- **AND** the catalog returns the unfiltered result set

#### Scenario: Filter form preserves selection on reload
- **WHEN** an authenticated user navigates to `/games?system=SNES&genre=RPG`
- **THEN** the `system` dropdown has `SNES` selected and the `genre` dropdown has `RPG` selected
- **AND** the `year` dropdown has "Todos" selected

#### Scenario: NULL values are excluded from facets
- **WHEN** the catalog renders and some rows have `genre = NULL`
- **THEN** the `genre` dropdown does not contain a blank, "null", or "—" option

### Requirement: Catalog provides a grid/list view toggle reflected in the URL
The system SHALL render a view toggle on `/games` that switches between two
rendering modes: `grid` (the existing card layout) and `list` (a table with one
row per game). The active mode SHALL be encoded in the URL via the `view`
parameter (`?view=grid` or `?view=list`); the default when `view` is missing
or has any value other than `grid`/`list` is `grid`. The toggle SHALL be
rendered as server-side links (no client-side JS required). Switching view
SHALL preserve active filters and the current `page`, but SHALL drop any
`sort` and `dir` parameters (those are list-view-only state).

#### Scenario: Default view is grid
- **WHEN** an authenticated user navigates to `/games` (no `view` param)
- **THEN** the catalog renders in grid mode (cards)

#### Scenario: Explicit list view
- **WHEN** an authenticated user navigates to `/games?view=list`
- **THEN** the catalog renders in list mode (table)
- **AND** the response HTML contains a `<table>` element with the games rows

#### Scenario: Toggle preserves filters and page
- **WHEN** an authenticated user is on `/games?system=SNES&page=2` (grid view) and clicks the "List" toggle
- **THEN** the browser navigates to `/games?system=SNES&page=2&view=list` (filters and page preserved)

#### Scenario: Toggle drops list-only state
- **WHEN** an authenticated user is on `/games?view=list&sort=year&dir=desc` and clicks the "Grid" toggle
- **THEN** the browser navigates to `/games?view=grid` (or `/games` with `view=grid` as default; either is acceptable)
- **AND** the URL does not contain `sort` or `dir`

#### Scenario: Invalid view value falls back to grid
- **WHEN** an authenticated user navigates to `/games?view=cards`
- **THEN** the catalog renders in grid mode (invalid value silently coerced to default)

### Requirement: Catalog list view supports per-column server-side sorting
When `view=list`, the catalog SHALL render a table whose column headers act as
sort controls. Clicking a header SHALL navigate to a URL whose `sort` parameter
is that column's field name; the `dir` parameter SHALL toggle between `asc`
and `desc` on successive clicks of the same column. Switching to a different
column SHALL default `dir` to `asc`. Sorting SHALL be performed in SQL on the
server (not in client JS). The list view SHALL render exactly these columns,
all sortable: `title`, `system`, `genre`, `release_year`, `developer`,
`emulator`, `host_machine`. The set of valid `sort` values SHALL be validated
server-side against an allowlist of those seven column names; any other value
SHALL be coerced to `title`. The `dir` parameter SHALL be coerced to `asc` if
it is not exactly `asc` or `desc`. The default sort when `view=list` is loaded
without `sort`/`dir` is `title ASC`. Every `ORDER BY` SHALL include `title
COLLATE NOCASE ASC` as a stable secondary key (omitted when `sort=title`).

#### Scenario: Default list sort is title ascending
- **WHEN** an authenticated user navigates to `/games?view=list` (no `sort`/`dir`)
- **THEN** rows are ordered by `title COLLATE NOCASE ASC`
- **AND** the `Title` column header indicates ascending sort (e.g. via an arrow or `aria-sort="ascending"`)

#### Scenario: Click column header sorts by that column ascending
- **WHEN** an authenticated user is on `/games?view=list` (sorting by title) and clicks the `Year` header
- **THEN** the browser navigates to `/games?view=list&sort=release_year&dir=asc`
- **AND** rows are ordered by `release_year ASC, title COLLATE NOCASE ASC`

#### Scenario: Clicking the active sort column toggles direction
- **WHEN** an authenticated user is on `/games?view=list&sort=release_year&dir=asc` and clicks the `Year` header
- **THEN** the browser navigates to `/games?view=list&sort=release_year&dir=desc`
- **AND** rows are ordered by `release_year DESC, title COLLATE NOCASE ASC`

#### Scenario: Sortable columns covered
- **WHEN** an authenticated user clicks any of the headers `Title`, `System`, `Genre`, `Year`, `Developer`, `Emulator`, `Played on`
- **THEN** the resulting URL has a `sort` value matching the column's underlying field (`title`, `system`, `genre`, `release_year`, `developer`, `emulator`, `host_machine` respectively)

#### Scenario: Server-side ordering
- **WHEN** an authenticated user navigates to `/games?view=list&sort=year&dir=desc`
- **AND** the page renders
- **THEN** the rows in the response HTML are in descending-year order, sorted by D1 (`release_year` is the field; the param name `year` is also accepted as an alias and coerced to `release_year`)
- **AND** no client-side JavaScript is required to produce the order

#### Scenario: Invalid sort falls back to title
- **WHEN** an authenticated user navigates to `/games?view=list&sort=description`
- **THEN** rows are ordered by `title COLLATE NOCASE ASC` (invalid sort silently coerced to allowlist default)

#### Scenario: Invalid dir falls back to ascending
- **WHEN** an authenticated user navigates to `/games?view=list&sort=year&dir=sideways`
- **THEN** rows are ordered by `release_year ASC, title COLLATE NOCASE ASC`

#### Scenario: List view never renders rom_path
- **WHEN** any list view row is rendered
- **THEN** the HTML response does not contain the substring of any game's `rom_path` value
- **AND** no column header is labelled "ROM path" or similar

#### Scenario: Sort controls are absent in grid view
- **WHEN** an authenticated user navigates to `/games?view=grid&sort=year&dir=desc`
- **THEN** the catalog renders in grid mode with the fixed `system, title` ordering
- **AND** the `sort` and `dir` parameters are ignored
- **AND** no sortable column headers are present in the response HTML

### Requirement: Catalog state is reflected in the URL and survives reload
The system SHALL serialize the full catalog state into the querystring of
`/games`: the active filters (`system`, `genre`, `year`), the view mode
(`view`), the list-view sort (`sort`, `dir`), and the current `page`. Reloading
or sharing the URL SHALL produce the same rendered state. Pagination links
("Previous" / "Next") SHALL preserve every other state parameter. Applying a
new filter via the form SHALL reset `page` to 1 (otherwise narrowed result
sets would land on an empty page).

#### Scenario: Pagination preserves filters and view
- **WHEN** an authenticated user is on `/games?system=SNES&view=list&sort=year&dir=desc&page=1` with more than one page of results
- **THEN** the "Next" link points to `/games?system=SNES&view=list&sort=year&dir=desc&page=2`

#### Scenario: Reload preserves state
- **WHEN** an authenticated user opens `/games?system=Mega%20Drive&genre=Platformer&view=list&sort=year&dir=desc` in a new browser tab
- **THEN** the catalog renders in list view with the `system` dropdown set to "Mega Drive", `genre` set to "Platformer", and rows sorted by `release_year DESC`

#### Scenario: Applying a filter resets page to 1
- **WHEN** an authenticated user is on `/games?page=4` and submits the filter form with `system=Game%20Boy`
- **THEN** the resulting URL is `/games?system=Game+Boy&view=<current view>` (no `page` parameter, or `page=1`)

