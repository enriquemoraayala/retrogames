# landing-page Specification

## Purpose
TBD - created by archiving change add-game-metadata-and-search. Update Purpose after archive.
## Requirements
### Requirement: Landing page displays a hero image
The system SHALL render `/` as a static page (`prerender = true`) featuring a
visually prominent hero image representing a Sega Mega Drive. The hero asset
SHALL be served from a static path under `public/` (no R2 binding required).
The page SHALL remain reachable without authentication (see the
`private-access` capability).

#### Scenario: Hero is present and uses a static asset
- **WHEN** a user navigates to `/`
- **THEN** the rendered HTML contains an `<img>` (or CSS background) whose `src` / URL points to a path served by Astro's static asset pipeline (e.g. `/hero-megadrive.svg`)
- **AND** the asset is bundled at build time, not fetched from R2 or a third-party CDN

#### Scenario: Landing is pre-rendered
- **WHEN** the project is built with `npm run build`
- **THEN** `/` is emitted as static HTML (`dist/index.html`) and is served without invoking the Workers runtime

#### Scenario: Landing remains publicly reachable
- **WHEN** an unauthenticated visitor requests `/`
- **THEN** the page is served without an Access challenge

### Requirement: Landing page exposes a search entry point
The system SHALL display an "Entrar" call-to-action on `/` that links to
`/games`. The landing SHALL NOT contain any search input, login form, or
direct deep-link to `/search` or `/api/search`. The Entrar link is the only
navigational entry point off the public landing. (The requirement title is
kept verbatim for spec-history continuity; in v3 the entry point became the
"Entrar" CTA to the protected area instead of a search box.)

#### Scenario: Entrar CTA is present
- **WHEN** a user is on `/`
- **THEN** the page contains a visible link or button labelled "Entrar" (or equivalent)
- **AND** its `href` is `/games`

#### Scenario: No search input on the landing
- **WHEN** a user views `/`
- **THEN** the rendered HTML contains no `<input type="search">` and no `<form action="/search">` element
- **AND** there is no visible "Browse full catalog" link separate from the Entrar CTA (they are unified)

#### Scenario: Entrar click triggers Access login for public visitors
- **WHEN** an unauthenticated visitor clicks the Entrar link
- **THEN** the browser navigates to `/games` and Cloudflare Access intercepts the request to present its login page

### Requirement: Landing page does not use copyrighted artwork by default
The system SHALL ship with a non-infringing placeholder hero asset (e.g. a
hand-drawn SVG silhouette of a Mega Drive) at the static path. The asset MAY
be replaced by the owner with a personally licensed image by overwriting the
file at the same path.

#### Scenario: Default ships placeholder
- **WHEN** the repository is freshly cloned and built without owner-supplied media
- **THEN** the hero asset is the placeholder SVG (no copyrighted photo of a real product)

#### Scenario: Owner overrides asset
- **WHEN** the owner places a custom image at `public/hero-megadrive.<ext>`
- **THEN** the landing page renders the new image without code changes

