## Why

The catalog is a personal collection for a single owner. Today every page (`/`,
`/catalog`, `/games/[slug]`, `/search`, `/api/search`) is reachable by anyone who
finds the URL. That is wrong for both privacy (ROM provenance, personal taste
data, future `host_machine` info) and for the project's intended use.

This change makes the app **private by default**. The only thing the public
internet may see is a small "splash" landing at `/` with a hero image and an
"Entrar" (Enter) button. Pressing the button hands the visitor to **Cloudflare
Access**, which performs authentication entirely outside our code, and only an
allow-listed identity (the owner's email) reaches the protected pages.

In the same change, the schema grows a new metadata field `host_machine`: the
physical device on which the owner actually plays the game (e.g. "Steam Deck",
"PC del salón"). This is conceptually distinct from `system` (the original
console) and `emulator` (the runtime program), and now that the app is private
we can safely store and surface it.

## What Changes

- **BREAKING**: Rename the catalog route from `/catalog` to `/games`. The
  "Entrar" button on the landing links to `/games` and Access intercepts it for
  login. `/catalog` returns HTTP 301 → `/games` for one release as a courtesy.
- **Public surface shrinks to one page**: `/` (the landing) plus the hero asset
  and its CSS. Nothing else is reachable without authentication.
- **Privacy is enforced at the edge by Cloudflare Access**, not by application
  code. The app stays oblivious to identity and sessions.
- **Landing CTA changes**: the current "Browse full catalog" link becomes a
  prominent **"Entrar"** button targeting `/games`. The hero search input is
  removed from the public landing (submitting it would just bounce a public
  visitor to Access; misleading UX) — the search lives inside the protected
  area.
- **New `host_machine` column** on `games` (TEXT, nullable), with an index for
  filtering, a free-text value (a controlled `machines` table is rejected for
  v3; see design).
- **Search gains a `host_machine` filter** in both `GET /api/search` and the
  `/search` page form. URL state and AND-logic semantics are unchanged.
- **Detail page (`/games/[slug]`) renders a "Played on" row** when
  `host_machine` is set; absent otherwise.
- **Seed update**: every existing seed row gets a sensible `host_machine` value;
  the Mega Drive exemplar row (`sonic-the-hedgehog-2`) is updated to include it
  among the all-fields-populated record.
- **Operational docs added** (`ACCESS.md` and DEPLOY.md updates): step-by-step
  Zero Trust dashboard configuration (self-hosted application + Bypass + Allow
  policies + identity provider). No secrets land in the repo.
- **Local dev caveat documented**: Cloudflare Access cannot be exercised in
  `wrangler dev`; preview/production are the only places to verify the privacy
  boundary end-to-end.

## Capabilities

### New Capabilities

- `private-access`: defines the edge-enforced privacy model — which routes are
  public, which are behind Cloudflare Access, what the login UX looks like, and
  how the app interacts (or rather, does not interact) with identity.

### Modified Capabilities

- `landing-page`: the public landing CTA becomes "Entrar" → `/games`, and the
  search input is removed from the public landing.
- `game-catalog`: the catalog route moves from `/catalog` to `/games`; old
  `/catalog` 301-redirects.
- `game-detail`: the back-to-catalog link now points to `/games`; the detail
  page renders an optional "Played on" row reflecting `host_machine`.
- `game-search`: `GET /api/search` accepts an optional `host_machine` filter
  parameter (exact match).
- `search-page`: the `/search` form gains a `host_machine` input; URL state
  reflects it; pagination preserves it.
- `d1-games-schema`: a `host_machine` column (TEXT, nullable) is added to
  `games`, plus an `idx_games_host_machine` index. Seed includes the new field
  for the Mega Drive exemplar row and every other row.

## Impact

- **Cloudflare account configuration**: Zero Trust must be enabled on the
  account, the domain must be onboarded to Cloudflare, and a self-hosted
  application must be created with the documented policies. None of this can be
  automated from the repo.
- **DNS**: the domain serving the Worker must be on Cloudflare so Access can
  intercept requests.
- **Routing**: `wrangler.toml` should declare a custom domain or route so Access
  applies (Access does not protect the default `*.workers.dev` URL).
- **Code touched**:
  `src/pages/index.astro` (landing CTA + remove hero search),
  `src/pages/catalog.astro` → moved to `src/pages/games/index.astro`,
  new `src/pages/catalog.astro` that 301-redirects,
  `src/pages/games/[slug].astro` (back link + "Played on" row),
  `src/pages/search.astro` (new filter input),
  `src/pages/api/search.ts` (new param),
  `src/components/GameCard.astro` (link target `/catalog` → `/games`),
  `src/layouts/Layout.astro` (nav link `/catalog` → `/games`),
  `src/lib/types.ts` (add `host_machine` to `Game` and `SearchFilters`),
  `src/lib/db.ts` (filter clause + mapper).
- **Data**: migration `db/migrations/003_host_machine.sql` (forward-only ALTER
  ADD COLUMN + CREATE INDEX); `db/seed.sql` rewritten with the new field.
- **Docs**: new `ACCESS.md`; `DEPLOY.md` updated with custom-domain + Access
  steps; `README.md` updated to describe the public/private split and the new
  filter; `openspec/project.md` updated with the privacy model and schema.
- **No new dependencies**: this change adds no npm packages and no runtime
  bindings beyond what the Worker already uses. Access lives at the edge, not
  in the bundle.
- **Security/threat model shift**: from "obscure but world-readable" to
  "world-blocked except landing, owner-only beyond". Worth re-checking on every
  future change that new routes default to *protected*, not *public*.
