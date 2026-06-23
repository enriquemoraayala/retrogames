## ADDED Requirements

### Requirement: Game detail page shows full game information
The system SHALL render a detail page at `/games/[slug]` showing all available fields
for a game: title, platform, year, genre, developer, description, and cover image.
The page SHALL be rendered server-side by querying D1 with the slug.

#### Scenario: Valid slug
- **WHEN** a user navigates to `/games/super-mario-world`
- **THEN** the system queries D1 for the game with `slug = 'super-mario-world'`
- **AND** renders the full game detail page with all available fields

#### Scenario: Missing optional fields
- **WHEN** a game has no `developer` or `description` in D1
- **THEN** those fields are omitted from the rendered page (not shown as empty/null)

#### Scenario: Unknown slug
- **WHEN** a user navigates to `/games/nonexistent-game`
- **THEN** the system returns HTTP 404
- **AND** renders a "Game not found" page

### Requirement: Detail page links back to catalog
The system SHALL include a navigational link back to `/catalog` on every detail page.

#### Scenario: Back navigation
- **WHEN** a user is on `/games/[slug]`
- **THEN** the page contains a visible link that navigates to `/catalog`
