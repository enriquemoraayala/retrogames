## 1. D1 Migration (`host_machine`)

- [x] 1.1 Create `db/migrations/003_host_machine.sql` with `ALTER TABLE games ADD COLUMN host_machine TEXT` and `CREATE INDEX IF NOT EXISTS idx_games_host_machine ON games(host_machine)`
- [x] 1.2 Create `db/migrations/003_host_machine_rollback.sql` that executes `ALTER TABLE games DROP COLUMN host_machine` (documented for ops; not auto-run)
- [x] 1.3 Update `package.json` `db:migrate:local` and `db:migrate:remote` scripts to chain `001 → 002 → 003`

## 2. Seed Update

- [x] 2.1 Rewrite `db/seed.sql` so every INSERT row includes a `host_machine` value (free-text)
- [x] 2.2 Ensure the Mega Drive exemplar row (`sonic-the-hedgehog-2`) has all of `developer`, `description`, `cover_url`, `emulator`, `rom_path`, **and** `host_machine` populated
- [x] 2.3 Append idempotent trailing `UPDATE` statements that backfill `host_machine` on any pre-existing rows that lack it (mirroring the v2 pattern for `emulator`/`rom_path`)

## 3. Types & Data Access

- [x] 3.1 Add `host_machine: string | null` to `Game` interface in `src/lib/types.ts`
- [x] 3.2 Add `host_machine?: string` to `SearchFilters`
- [x] 3.3 Update `searchGames()` in `src/lib/db.ts` to accept and apply the `host_machine` filter (exact equality)
- [x] 3.4 Confirm `toPublicGame()` continues to omit only `rom_path` — `host_machine` is intentionally public

## 4. Search API

- [x] 4.1 Update `src/pages/api/search.ts` to read `?host_machine=` from the querystring and pass it through to `searchGames`
- [x] 4.2 Smoke-check that the JSON response still excludes `rom_path` (guaranteed by `PublicGame` mapper) and now includes `host_machine` when set

## 5. Route Rename `/catalog` → `/games`

- [x] 5.1 Move `src/pages/catalog.astro` to `src/pages/games/index.astro` (preserve `prerender = false` and the existing pagination / Cache-Control logic)
- [x] 5.2 Create a new minimal `src/pages/catalog.astro` whose only logic is `return Astro.redirect('/games' + Astro.url.search, 301)`; set `prerender = false`
- [x] 5.3 Update `src/layouts/Layout.astro` header nav: change the "Catalog" link's `href` from `/catalog` to `/games`
- [x] 5.4 Update `src/components/GameCard.astro` if any internal href uses `/catalog` (the detail link `/games/[slug]` is unchanged)
- [x] 5.5 Update `src/pages/games/[slug].astro` back link: `href="/catalog"` → `href="/games"`; update label if needed

## 6. Detail Page — "Played on"

- [x] 6.1 In `src/pages/games/[slug].astro` add a conditional "Played on" row that renders only when `game.host_machine` is non-null
- [x] 6.2 Apply the same `<dt>/<dd>` (or equivalent) styling already used for "Run with" so the new row visually matches

## 7. Search Page — host_machine filter

- [x] 7.1 In `src/pages/search.astro` add a new `host_machine` input to the filter form, pre-populated from `Astro.url.searchParams.get('host_machine')`
- [x] 7.2 Pass `host_machine` into the `SearchFilters` object that is sent to `searchGames`
- [x] 7.3 Ensure pagination URLs (the `URLSearchParams` helper) include the `host_machine` value so paging preserves the filter
- [x] 7.4 Update the "Clear filters" link — it already points to bare `/search`, so this is a no-op verification

## 8. Landing Page — "Entrar" CTA, remove search

- [x] 8.1 Edit `src/pages/index.astro`: remove the hero `<form>` (the search input + submit button) entirely
- [x] 8.2 Replace the existing "Browse full catalog" link with a single prominent "Entrar" button/link whose `href="/games"`
- [x] 8.3 Update the scoped landing CSS so the Entrar CTA is the visual focal point of the hero overlay
- [x] 8.4 Verify the landing still passes `prerender = true` (no Astro.locals access)

## 9. Cloudflare Access — Documentation

- [x] 9.1 Create `ACCESS.md` with sections: Prerequisites, Self-hosted application, Bypass policy (with exact path list), Allow policy (owner email), Identity provider choice, Verification checklist, workers.dev caveat, Rotation/rollback
- [x] 9.2 Update `DEPLOY.md`: link to `ACCESS.md` before the `wrangler deploy` step; add a "custom domain / routes" subsection explaining that Access requires a non-`workers.dev` hostname
- [x] 9.3 Note in `DEPLOY.md` that `wrangler dev` runs unauthenticated and the privacy boundary can only be verified post-deploy
- [x] 9.4 Update `README.md`: add a "Privacy model" subsection summarising the public/protected split and pointing at `ACCESS.md`
- [x] 9.5 Update `openspec/project.md`: add a Privacy section, refresh the route table to show `/` public vs `/games`+others protected, and add the `host_machine` column to the schema table

## 10. Local Verification

- [x] 10.1 Run `npm run db:migrate:local` and confirm via `PRAGMA table_info(games)` that `host_machine` is present
- [x] 10.2 Run `npm run db:seed:local` and verify a row has `host_machine = 'Steam Deck'` (or similar) — at least the Mega Drive exemplar
- [x] 10.3 `npm run build` succeeds with no type errors
- [x] 10.4 `wrangler dev` smoke tests:
  - `/` shows the Entrar CTA, no search form, no nav link to anything else hostile
  - `/games` responds (no Access locally, expected) and renders the catalog
  - `/catalog` returns HTTP 301 to `/games`
  - `/games/sonic-the-hedgehog-2` shows "Played on: Steam Deck"
  - `/search?host_machine=Steam%20Deck` filters correctly
  - `/api/search?host_machine=Steam%20Deck` returns JSON including `host_machine` and excluding `rom_path`
- [x] 10.5 `npx wrangler deploy --dry-run` succeeds

## 11. Post-Deploy Verification (manual, documented)

- [x] 11.1 In `ACCESS.md` provide a step-by-step incognito-browser checklist: `/` loads without prompt, `/games` triggers Access login, post-login `/games` and `/games/[slug]` and `/search` and `/api/search` all work
- [x] 11.2 In `ACCESS.md` list every bypassed asset path and instruct the operator to fetch each from incognito and verify the response is the expected asset, not an HTML page
- [x] 11.3 In `ACCESS.md` document how to test rotation: change identity provider in dashboard → existing sessions still valid until expiry → new logins use the new provider
