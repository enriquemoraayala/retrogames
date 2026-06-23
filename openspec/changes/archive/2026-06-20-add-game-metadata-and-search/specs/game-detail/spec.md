## MODIFIED Requirements

### Requirement: Game detail page shows full game information
The system SHALL render a detail page at `/games/[slug]` showing all publicly visible
fields for a game: title, system, release year, genre, developer, description,
emulator, and cover image. The page SHALL be rendered server-side by querying D1
with the slug. The `rom_path` column SHALL NOT be rendered on the page.

#### Scenario: Valid slug
- **WHEN** a user navigates to `/games/super-mario-world`
- **THEN** the system queries D1 for the game with `slug = 'super-mario-world'`
- **AND** renders the full game detail page with all publicly visible fields
- **AND** the page does NOT contain the value of `rom_path` anywhere in the response

#### Scenario: Missing optional fields
- **WHEN** a game has no `developer`, `description`, or `emulator` in D1
- **THEN** those fields are omitted from the rendered page (not shown as empty/null)

#### Scenario: Emulator field rendered when present
- **WHEN** a game has a non-null `emulator` value
- **THEN** the detail page shows a "Run with" (or equivalent) label and the emulator name

#### Scenario: Unknown slug
- **WHEN** a user navigates to `/games/nonexistent-game`
- **THEN** the system returns HTTP 404
- **AND** renders a "Game not found" page
