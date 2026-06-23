# game-detail Specification

## Purpose
TBD - created by archiving change add-retro-games-catalog. Update Purpose after archive.
## Requirements
### Requirement: Game detail page shows full game information
The system SHALL render a detail page at `/games/[slug]` showing all publicly
visible fields for a game: title, system, release year, genre, developer,
description, emulator, host machine (when set), and cover image. The page
SHALL be rendered server-side by querying D1 with the slug. The `rom_path`
column SHALL NOT be rendered on the page.

#### Scenario: Valid slug
- **WHEN** an authenticated user navigates to `/games/super-mario-world`
- **THEN** the system queries D1 for the game with `slug = 'super-mario-world'`
- **AND** renders the full game detail page with all publicly visible fields
- **AND** the page does NOT contain the value of `rom_path` anywhere in the response

#### Scenario: Missing optional fields
- **WHEN** a game has no `developer`, `description`, `emulator`, or `host_machine` in D1
- **THEN** those fields are omitted from the rendered page (not shown as empty/null)

#### Scenario: Emulator field rendered when present
- **WHEN** a game has a non-null `emulator` value
- **THEN** the detail page shows a "Run with" (or equivalent) label and the emulator name

#### Scenario: Host machine rendered when present
- **WHEN** a game has a non-null `host_machine` value (e.g. `'Steam Deck'`)
- **THEN** the detail page shows a "Played on" (or equivalent) label and the host machine name

#### Scenario: Host machine omitted when absent
- **WHEN** a game has `host_machine IS NULL`
- **THEN** the detail page does not render the "Played on" label or row

#### Scenario: Unknown slug
- **WHEN** an authenticated user navigates to `/games/nonexistent-game`
- **THEN** the system returns HTTP 404
- **AND** renders a "Game not found" page

### Requirement: Detail page links back to catalog
The system SHALL include a navigational link back to `/games` on every
detail page (updated from `/catalog` in v3).

#### Scenario: Back navigation
- **WHEN** an authenticated user is on `/games/[slug]`
- **THEN** the page contains a visible link whose `href` is `/games`

