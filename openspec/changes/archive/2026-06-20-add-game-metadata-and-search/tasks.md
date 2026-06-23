## 1. D1 Migration

- [x] 1.1 Create `db/migrations/002_metadata.sql` with `ALTER TABLE ... RENAME COLUMN` (platform→system, year→release_year) and `ADD COLUMN` for `emulator`, `rom_path`
- [x] 1.2 Drop old indices `idx_games_platform`, `idx_games_year`; create `idx_games_system`, `idx_games_release_year`, `idx_games_developer` (all `IF [NOT] EXISTS` guarded)
- [x] 1.3 Create `db/migrations/002_metadata_rollback.sql` that reverses the rename and drops the two new columns (documented for ops, not auto-applied)

## 2. Seed Update

- [x] 2.1 Rewrite `db/seed.sql` using the new column names (`system`, `release_year`) and add `emulator` for every game
- [x] 2.2 Backfill at least one Mega Drive entry with non-null values for ALL of `developer`, `description`, `cover_url`, `emulator`, `rom_path`
- [x] 2.3 Append trailing idempotent `UPDATE` statements so re-applying the seed fills `emulator`/`rom_path` on any pre-existing rows that lack them

## 3. Types & Data Access

- [x] 3.1 Update `Game` interface in `src/lib/types.ts`: rename `platform`→`system`, `year`→`release_year`, add `emulator: string | null`, add `rom_path: string | null`
- [x] 3.2 Add `PublicGame` type (omits `rom_path`) and a `toPublicGame()` mapper used by every public-facing query helper
- [x] 3.3 Update `SearchFilters` interface: rename `platform`→`system`, add `developer`. Field name `year` stays (still maps to `release_year` column).
- [x] 3.4 Update `searchGames()` in `src/lib/db.ts`: WHERE clauses use new column names, accept new `developer` filter, return `PublicGame[]`
- [x] 3.5 Update `getGames()` and `getGameBySlug()` to return `PublicGame` (no `rom_path` in their result shape)

## 4. Search API

- [x] 4.1 Update `src/pages/api/search.ts` parameter parsing: read `?system=` (drop `?platform=`), add `?developer=`, keep `?year=` mapping to `release_year` filter
- [x] 4.2 Verify API response JSON never includes `rom_path` (covered by `PublicGame` mapper; add a defensive `delete` if needed)

## 5. Catalog Page Update

- [x] 5.1 Update `src/components/GameCard.astro` to read `system` and `release_year` from props (was `platform`/`year`)
- [x] 5.2 Update `src/pages/catalog.astro` import/usage to match the renamed `Game` shape

## 6. Detail Page Update

- [x] 6.1 Update `src/pages/games/[slug].astro` labels: "Platform"→"System", "Year"→"Release Year"
- [x] 6.2 Add conditional "Run with" row that renders only when `game.emulator` is non-null
- [x] 6.3 Add an assertion comment confirming `rom_path` is intentionally not rendered

## 7. Landing Page

- [x] 7.1 Create `public/hero-megadrive.svg` — a hand-drawn, non-infringing SVG silhouette of a Mega Drive
- [x] 7.2 Rewrite `src/pages/index.astro` (still `prerender = true`): hero section with the SVG, search form posting to `/search` (`method="GET"`), and "Browse full catalog" link to `/catalog`
- [x] 7.3 Add minimal landing-page CSS so the hero fills the viewport and the search box is visually prominent

## 8. Search Page

- [x] 8.1 Create `src/pages/search.astro` (`prerender = false`)
- [x] 8.2 Read `title`, `system`, `year`, `developer`, `genre`, `page` from `Astro.url.searchParams`; pre-populate matching form inputs
- [x] 8.3 Build filter form with `method="GET"` and `action="/search"` so submission updates the URL
- [x] 8.4 Call `searchGames()` with the parsed filters and render results using the existing `GameCard` component
- [x] 8.5 Render empty-state copy when no filters are set; "No matches found" when filters yield zero rows
- [x] 8.6 Render pagination links that preserve all current filters (use `Astro.url.searchParams` to build the next/prev URLs)
- [x] 8.7 Add a "Clear filters" link that navigates to bare `/search`

## 9. Navigation Update

- [x] 9.1 Update `src/layouts/Layout.astro` header nav: add a "Search" link to `/search` alongside the existing "Catalog" link

## 10. Local Verification

- [x] 10.1 Run `npm run db:migrate:local` (applies `002_metadata.sql`) and inspect schema with `PRAGMA table_info(games)`
- [x] 10.2 Re-run `npm run db:seed:local` and confirm a Mega Drive row has all five new/renamed fields populated
- [x] 10.3 `npm run build` succeeds with no type errors
- [x] 10.4 `wrangler dev` smoke tests: `/` shows hero + search box; `/search?system=Mega%20Drive` filters; `/games/<mega-drive-slug>` shows "Run with"; `/api/search?system=SNES&developer=Nintendo%20EAD` returns expected JSON with no `rom_path` key
- [x] 10.5 `npx wrangler deploy --dry-run` succeeds

## 11. Documentation

- [x] 11.1 Update `DEPLOY.md` with the new migration step (`002_metadata.sql`) and the rollback procedure
- [x] 11.2 Update `README.md` "Pages & endpoints" table to include `/search` and clarify `/` is now a real landing
- [x] 11.3 Note in README how to replace `public/hero-megadrive.svg` with a personally licensed image
- [x] 11.4 Update `openspec/project.md` schema table to reflect the new columns and renames
