# private-access Specification

## Purpose
TBD - created by archiving change add-private-access-and-host-machine. Update Purpose after archive.
## Requirements
### Requirement: Only the landing page is publicly reachable
The system SHALL be private by default. Only the landing page (`/`) and the
static assets it needs to render (the hero image, Astro-generated CSS/JS
chunks, and a favicon if present) SHALL be reachable without authentication.
Every other route — including `/games`, `/games/[slug]`, `/search`,
`/api/search`, `/catalog` (legacy), and any future route — SHALL be protected
by Cloudflare Access.

#### Scenario: Public landing is reachable without authentication
- **WHEN** an unauthenticated visitor requests `GET https://<domain>/`
- **THEN** Cloudflare Access does not prompt for login
- **AND** the Worker returns the landing HTML (HTTP 200)

#### Scenario: Hero asset is reachable without authentication
- **WHEN** an unauthenticated visitor requests `GET https://<domain>/hero-megadrive.svg`
- **THEN** Access does not prompt for login
- **AND** the SVG is returned (HTTP 200, `Content-Type: image/svg+xml`)

#### Scenario: Catalog is blocked for unauthenticated visitors
- **WHEN** an unauthenticated visitor requests `GET https://<domain>/games`
- **THEN** Cloudflare Access intercepts the request before the Worker runs
- **AND** the visitor is redirected to the Access-hosted login page

#### Scenario: Detail page is blocked for unauthenticated visitors
- **WHEN** an unauthenticated visitor requests `GET https://<domain>/games/sonic-the-hedgehog-2`
- **THEN** Access intercepts the request and shows the login page

#### Scenario: Search page is blocked for unauthenticated visitors
- **WHEN** an unauthenticated visitor requests `GET https://<domain>/search?system=SNES`
- **THEN** Access intercepts and shows the login page

#### Scenario: Search API is blocked for unauthenticated visitors
- **WHEN** an unauthenticated client requests `GET https://<domain>/api/search?title=mario`
- **THEN** Access intercepts and returns an authentication challenge (not JSON results)

#### Scenario: New routes are protected by default
- **WHEN** a developer adds a new route (e.g. `/admin`) without updating Access
- **THEN** the route falls under the default Allow policy and remains accessible only to allow-listed identities

### Requirement: Authentication is performed entirely by Cloudflare Access
The system SHALL NOT contain application-level authentication code (no login
form, no session middleware, no password handling, no cookies set or read by
the Worker for authentication purposes). The login experience SHALL be the
Access-hosted page; on success Access SHALL forward the original request to
the Worker, and the Worker SHALL serve the same response it would for a
direct request.

#### Scenario: No login form in the codebase
- **WHEN** the repository is searched for a login form or password input
- **THEN** no such form exists in `src/pages/` or `src/components/`

#### Scenario: Authenticated request reaches the Worker
- **WHEN** an allow-listed visitor authenticates via Access and is forwarded to `/games`
- **THEN** the Worker receives a request indistinguishable from any other GET (no extra Access-specific code path is required to handle it)
- **AND** returns the catalog HTML normally

#### Scenario: Access session expires
- **WHEN** an authenticated session expires (per Access policy)
- **THEN** the next request to a protected route is intercepted by Access again
- **AND** the Worker is not involved in the renewal

### Requirement: The landing page provides an "Entrar" entry point into the protected area
The system SHALL render an "Entrar" (Enter) call-to-action on `/` whose href
points to `/games`. Following the link SHALL be the only mechanism by which a
public visitor reaches the protected area; the click itself triggers Access's
login flow because `/games` is protected.

#### Scenario: Entrar CTA is present
- **WHEN** a user views `/`
- **THEN** the page contains a visible link or button whose accessible label is "Entrar" (or equivalent)
- **AND** the link's `href` is `/games`

#### Scenario: Entrar triggers the Access login flow
- **WHEN** an unauthenticated visitor clicks the Entrar link
- **THEN** the browser navigates to `/games`
- **AND** Cloudflare Access intercepts the navigation and presents the login page

#### Scenario: Entrar returns to the catalog after login
- **WHEN** an allow-listed visitor completes the Access login flow that was triggered by the Entrar link
- **THEN** the browser ends up on `/games` showing the catalog

### Requirement: Cloudflare Access configuration is documented reproducibly
The system SHALL ship a document (`ACCESS.md`) describing every step required
to recreate the Cloudflare Access configuration from scratch in the Zero
Trust dashboard: prerequisites, the self-hosted application definition, the
Bypass policy (`/` and listed assets), the Allow policy (owner email, `/*`),
and the identity provider choice.

#### Scenario: Documentation exists
- **WHEN** a fresh contributor reads `ACCESS.md`
- **THEN** they can recreate the Access application without consulting external sources

#### Scenario: Document includes the exact bypass list
- **WHEN** a reader inspects the Bypass policy section
- **THEN** it lists the exact path patterns that must be public (`/`, `/hero-megadrive.*`, `/_astro/*`, `/favicon.*`, `/robots.txt`)

#### Scenario: Document warns about the workers.dev URL
- **WHEN** a reader reaches the deployment section of `ACCESS.md`
- **THEN** the document explicitly states that the default `*.workers.dev` hostname is **not** protected by Access and recommends either disabling it or treating it as public

### Requirement: No secrets are committed to the repository
The system SHALL NOT commit any Access policy secret, Cloudflare API token,
identity-provider client secret, or owner email-as-secret into source
control. Configuration that contains secrets SHALL live exclusively in the
Cloudflare dashboard or in `wrangler secret`-managed values.

#### Scenario: Repository search finds no Access secret
- **WHEN** the repository is grepped for tokens / secrets matching known patterns
- **THEN** no matches are found in tracked files

#### Scenario: Documentation tells the reader where secrets live
- **WHEN** a reader needs to rotate the identity-provider credentials
- **THEN** `ACCESS.md` directs them to the Cloudflare Zero Trust dashboard rather than to a file in the repository

### Requirement: Local development cannot exercise the Access boundary
The system SHALL document that Cloudflare Access does not run inside
`wrangler dev`, so the privacy boundary cannot be verified locally. The docs
SHALL describe how to verify it instead (deploy to a preview environment and
hit it from an incognito session).

#### Scenario: Documentation flags the local-dev caveat
- **WHEN** a reader follows `DEPLOY.md` or `ACCESS.md`
- **THEN** the docs state that `wrangler dev` serves every route unauthenticated, and that the privacy boundary must be verified post-deploy

