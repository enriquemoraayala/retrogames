## ADDED Requirements

### Requirement: Landing page displays a hero image
The system SHALL render `/` as a static page (`prerender = true`) featuring a
visually prominent hero image representing a Sega Mega Drive. The hero asset
SHALL be served from a static path under `public/` (no R2 binding required for v1).

#### Scenario: Hero is present and uses a static asset
- **WHEN** a user navigates to `/`
- **THEN** the rendered HTML contains an `<img>` (or CSS background) whose `src` / URL points to a path served by Astro's static asset pipeline (e.g. `/hero-megadrive.svg` or `/hero-megadrive.webp`)
- **AND** the asset is bundled at build time, not fetched from R2 or a third-party CDN

#### Scenario: Landing is pre-rendered
- **WHEN** the project is built with `npm run build`
- **THEN** `/` is emitted as static HTML (`dist/index.html`) and is served without invoking the Workers runtime

### Requirement: Landing page exposes a search entry point
The system SHALL display a search input on the landing page that, when submitted,
navigates to `/search?title=<value>`. The page SHALL also include a visible link to
`/catalog`.

#### Scenario: Search submission from landing
- **WHEN** a user types "zelda" into the landing search box and submits the form
- **THEN** the browser navigates to `/search?title=zelda`

#### Scenario: Catalog link present
- **WHEN** a user is on `/`
- **THEN** the page contains a visible link or button whose href is `/catalog`

### Requirement: Landing page does not use copyrighted artwork by default
The system SHALL ship with a non-infringing placeholder hero asset (e.g. a hand-drawn
SVG silhouette of a Mega Drive) at the static path. The asset MAY be replaced by the
owner with a personally licensed image by overwriting the file at the same path.

#### Scenario: Default ships placeholder
- **WHEN** the repository is freshly cloned and built without owner-supplied media
- **THEN** the hero asset is the placeholder SVG (no copyrighted photo of a real product)

#### Scenario: Owner overrides asset
- **WHEN** the owner places a custom image at `public/hero-megadrive.<ext>`
- **THEN** the landing page renders the new image without code changes
