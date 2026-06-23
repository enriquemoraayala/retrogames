## ADDED Requirements

### Requirement: Search page renders a filter form driven by URL state
The system SHALL expose a server-rendered page at `/search` that renders a filter
form with inputs for `title`, `system`, `year`, `developer`, and `genre`. Each input
SHALL be pre-populated from the corresponding `Astro.url.searchParams` entry so the
form reflects the current URL state on every render.

#### Scenario: Empty search page
- **WHEN** a user navigates to `/search` with no query parameters
- **THEN** the page renders the filter form with empty inputs
- **AND** the page renders an empty results region with placeholder copy (e.g. "Use the filters above to find a game")

#### Scenario: URL params populate the form
- **WHEN** a user navigates to `/search?system=SNES&genre=RPG`
- **THEN** the rendered form's `system` input has value `SNES` and the `genre` input has value `RPG`

#### Scenario: Form submission updates the URL
- **WHEN** a user enters filters and submits the form
- **THEN** the browser navigates to `/search?<filters as querystring>` (form `method="GET"` with `action="/search"`)

### Requirement: Search page returns paginated, filtered results
The system SHALL execute the same filtering logic as `/api/search` (AND across all
supplied filters) and render the results as game cards with pagination controls.
The `rom_path` column SHALL NOT appear anywhere in the rendered HTML.

#### Scenario: Filtered results render server-side
- **WHEN** a user navigates to `/search?system=Mega%20Drive`
- **THEN** the page renders only games whose `system = 'Mega Drive'`
- **AND** the HTML response contains the matched game titles (not loaded via client-side fetch)

#### Scenario: No results state
- **WHEN** the active filters yield zero matches
- **THEN** the page renders a "No matches found" message and no pagination controls

#### Scenario: Pagination preserves filters
- **WHEN** a user is on `/search?system=SNES&page=1` with more than one page of results
- **THEN** the "Next" link points to `/search?system=SNES&page=2` (i.e. retains all current filters)

#### Scenario: rom_path is never rendered
- **WHEN** any search result is rendered on the page
- **THEN** the HTML response does not contain the substring of any game's `rom_path` value

### Requirement: Search page is shareable via URL
The system SHALL ensure that a fully-qualified `/search?...` URL, when opened in a
fresh browser session, renders the same filter form state and result set as it did
for the original sender (no client-only state).

#### Scenario: Cold-load of shared URL
- **WHEN** a user opens `/search?title=zelda&system=Nintendo%2064` in a new browser
- **THEN** the page renders with `title=zelda`, `system=Nintendo 64` pre-filled in the form
- **AND** the result set matches that filter combination
