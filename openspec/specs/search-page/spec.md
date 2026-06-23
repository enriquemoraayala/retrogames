# search-page Specification

## Purpose
TBD - created by archiving change add-game-metadata-and-search. Update Purpose after archive.
## Requirements
### Requirement: Search page renders a filter form driven by URL state
The system SHALL expose a server-rendered page at `/search` that renders a
filter form with inputs for `title`, `system`, `year`, `developer`, `genre`,
and `host_machine`. Each input SHALL be pre-populated from the corresponding
`Astro.url.searchParams` entry so the form reflects the current URL state on
every render.

#### Scenario: Empty search page
- **WHEN** an authenticated user navigates to `/search` with no query parameters
- **THEN** the page renders the filter form with empty inputs
- **AND** the page renders an empty results region with placeholder copy (e.g. "Use the filters above to find a game")

#### Scenario: URL params populate the form
- **WHEN** an authenticated user navigates to `/search?system=SNES&genre=RPG&host_machine=Steam%20Deck`
- **THEN** the rendered form's `system` input has value `SNES`, the `genre` input has value `RPG`, and the `host_machine` input has value `Steam Deck`

#### Scenario: Form submission updates the URL
- **WHEN** an authenticated user enters filters and submits the form
- **THEN** the browser navigates to `/search?<filters as querystring>` (form `method="GET"` with `action="/search"`)

### Requirement: Search page returns paginated, filtered results
The system SHALL execute the same filtering logic as `/api/search` (AND
across all supplied filters, including `host_machine`) and render the results
as game cards with pagination controls. The `rom_path` column SHALL NOT
appear anywhere in the rendered HTML.

#### Scenario: Filtered results render server-side
- **WHEN** an authenticated user navigates to `/search?system=Mega%20Drive`
- **THEN** the page renders only games whose `system = 'Mega Drive'`
- **AND** the HTML response contains the matched game titles (not loaded via client-side fetch)

#### Scenario: Filtered by host machine
- **WHEN** an authenticated user navigates to `/search?host_machine=Steam%20Deck`
- **THEN** the page renders only games whose `host_machine = 'Steam Deck'`

#### Scenario: No results state
- **WHEN** the active filters yield zero matches
- **THEN** the page renders a "No matches found" message and no pagination controls

#### Scenario: Pagination preserves filters
- **WHEN** an authenticated user is on `/search?system=SNES&host_machine=Steam%20Deck&page=1` with more than one page of results
- **THEN** the "Next" link points to `/search?system=SNES&host_machine=Steam+Deck&page=2` (i.e. retains all current filters)

#### Scenario: rom_path is never rendered
- **WHEN** any search result is rendered on the page
- **THEN** the HTML response does not contain the substring of any game's `rom_path` value

### Requirement: Search page is shareable via URL
The system SHALL ensure that a fully-qualified `/search?...` URL, when opened
in a fresh authenticated session, renders the same filter form state and
result set as it did for the original sender (no client-only state). The
`/search` route is itself behind Cloudflare Access, so the recipient SHALL be
prompted to authenticate before seeing the results.

#### Scenario: Cold-load of shared URL by authenticated user
- **WHEN** an authenticated user opens `/search?title=zelda&host_machine=Steam%20Deck` in a new browser
- **THEN** the page renders with `title=zelda` and `host_machine=Steam Deck` pre-filled in the form
- **AND** the result set matches that filter combination

#### Scenario: Shared URL hit by unauthenticated user
- **WHEN** an unauthenticated visitor opens `/search?title=zelda`
- **THEN** Cloudflare Access intercepts the request and prompts for login before any page is rendered

