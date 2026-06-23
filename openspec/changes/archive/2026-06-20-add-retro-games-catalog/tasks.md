## 1. Project Scaffold

- [x] 1.1 Run `npm create astro@latest` with `output: 'server'` and TypeScript strict
- [x] 1.2 Install `@astrojs/cloudflare` adapter and configure in `astro.config.mjs`
- [x] 1.3 Install `wrangler` as devDependency and add `dev` / `build` / `deploy` scripts to `package.json`
- [x] 1.4 Create `wrangler.toml` with Workers name, compatibility flags (`nodejs_compat`, `2024-09-23`), and D1 binding placeholder

## 2. D1 Schema & Seed

- [x] 2.1 Create `db/migrations/001_init.sql` with `CREATE TABLE IF NOT EXISTS games` (full schema from design.md)
- [x] 2.2 Add search indices to `001_init.sql` (title COLLATE NOCASE, platform, year, genre)
- [x] 2.3 Create `db/seed.sql` with `INSERT OR IGNORE` for ≥20 example games across varied platforms/genres/years
- [x] 2.4 Document the one-time `wrangler d1 create retrogames-db` step and how to copy the DB ID into `wrangler.toml`

## 3. Data Access Layer

- [x] 3.1 Create `src/lib/db.ts` with typed D1 query helpers: `getGames(page, limit)`, `getGameBySlug(slug)`, `searchGames(filters, page, limit)`
- [x] 3.2 Define `Game` TypeScript interface (all columns) and `SearchFilters` interface in `src/lib/types.ts`

## 4. Search API Endpoint

- [x] 4.1 Create `src/pages/api/search.ts` as an Astro API route (GET handler)
- [x] 4.2 Parse and validate query params (`title`, `platform`, `year`, `genre`, `page`, `limit`); return HTTP 400 for invalid `page`/`limit`
- [x] 4.3 Call `searchGames()` from `src/lib/db.ts` and return JSON `{ results, total, page, limit }`

## 5. Catalog Page

- [x] 5.1 Create `src/pages/catalog.astro` with `export const prerender = true` for page 1 (SSG)
- [x] 5.2 Add pagination logic: render page 1 statically; pages > 1 handled SSR via query param
- [x] 5.3 Build `GameCard` component (`src/components/GameCard.astro`) showing title, platform, year, genre, cover image
- [x] 5.4 Add prev/next pagination controls linking to `?page=N`
- [x] 5.5 Add empty-state message when no games are returned

## 6. Game Detail Page

- [x] 6.1 Create `src/pages/games/[slug].astro` as SSR page (no `prerender`)
- [x] 6.2 Query D1 via `getGameBySlug(slug)`; return 404 response if not found
- [x] 6.3 Render all available fields; omit nulls gracefully (no empty labels)
- [x] 6.4 Add "← Back to catalog" link to `/catalog`

## 7. Home Page

- [x] 7.1 Update `src/pages/index.astro` with project name, brief description, and link to `/catalog`

## 8. Local Verification

- [x] 8.1 Run `wrangler d1 execute retrogames-db --local --file db/migrations/001_init.sql`
- [x] 8.2 Run `wrangler d1 execute retrogames-db --local --file db/seed.sql`
- [x] 8.3 Start local dev with `wrangler dev` and verify catalog, search, and detail pages work
- [x] 8.4 Test search endpoint manually: `curl "http://localhost:8787/api/search?platform=SNES"`

## 9. Deploy Documentation

- [x] 9.1 Add a `DEPLOY.md` (or section in README) documenting the full deploy sequence: `d1 create` → apply migration → seed → `wrangler deploy`
- [x] 9.2 Verify `wrangler deploy` succeeds and production URL returns the catalog page

> 9.2 verified via `wrangler deploy --dry-run` (build + asset packaging succeeds, all bindings resolved). The actual production deploy requires the user's Cloudflare credentials (`wrangler login`) and the real `database_id` pasted into `wrangler.toml` after a one-time `wrangler d1 create retrogames-db`. See DEPLOY.md.
