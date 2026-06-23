## 1. D1 — emulator index (migration 004)

- [x] 1.1 Create `db/migrations/004_emulator_index.sql` with `CREATE INDEX IF NOT EXISTS idx_games_emulator ON games(emulator);`
- [x] 1.2 Create `db/migrations/004_emulator_index_rollback.sql` with `DROP INDEX IF EXISTS idx_games_emulator;`
- [x] 1.3 Update `package.json` — extend `db:migrate:local` and `db:migrate:remote` to chain 001 → 002 → 003 → 004
- [x] 1.4 Apply locally: `npm run db:migrate:local`, verify `PRAGMA index_list('games')` includes `idx_games_emulator`

## 2. Types

- [x] 2.1 In `src/lib/types.ts`, add `CatalogView = 'grid' | 'list'`
- [x] 2.2 Add `CatalogSortField` union of the 7 allowlisted columns (`'title' | 'system' | 'genre' | 'release_year' | 'developer' | 'emulator' | 'host_machine'`) and `CatalogSortDir = 'asc' | 'desc'`
- [x] 2.3 Add `CatalogFacets = { systems: string[]; genres: string[]; years: number[] }`
- [x] 2.4 Add `CatalogQuery` interface bundling `filters` (subset of `SearchFilters` for system/genre/year), `view`, `sort?`, `dir?`, `page`, `limit`

## 3. DB layer — facets and catalog query

- [x] 3.1 Add `getCatalogFacets(db): Promise<CatalogFacets>` in `src/lib/db.ts`; runs 3 DISTINCT queries via `Promise.all`; excludes NULLs; sorts systems/genres ASC NOCASE, years DESC
- [x] 3.2 Extract a private `buildWhere(filters)` helper from `searchGames` so it can be shared with the new catalog query (no behaviour change to `searchGames`)
- [x] 3.3 Add `getCatalogGames(db, query: CatalogQuery): Promise<PaginatedGames>` in `src/lib/db.ts`:
  - validate `view` (default `grid`), `sort` (allowlist → `title`), `dir` (`asc`/`desc` → `asc`), `year` (positive integer or undefined)
  - build `ORDER BY` per design Decision 3 (grid → `system, title`; list → `<sortCol> <dir>, title` tiebreaker)
  - reuse `buildWhere` for filters
  - keep `safePage`/`safeLimit` clamping consistent with `searchGames`
- [x] 3.4 Map all rows through `toPublicGame` (so `rom_path` is stripped)

## 4. URL helper

- [x] 4.1 Add `src/lib/catalog-url.ts` exporting `buildCatalogUrl(state) → string`:
  - omits keys whose value is empty string / undefined / default
  - canonical key order: `system, genre, year, view, sort, dir, page`
  - omits `view=grid` (default), `dir=asc` (default), `page=1` (default)
  - omits `sort`/`dir` when `view=grid`
- [x] 4.2 Add `nextSortLink(currentState, column) → string` helper: if same column, toggle dir; else new column with `asc`; always resets `page=1`
- [x] 4.3 Add `toggleViewLink(currentState, newView) → string` helper: preserves filters and page, drops sort/dir

## 5. Catalog page — server logic

- [x] 5.1 In `src/pages/games/index.astro`, parse all 7 querystring params (`system`, `genre`, `year`, `view`, `sort`, `dir`, `page`) with the same forgiving validation as the helpers
- [x] 5.2 Call `getCatalogGames` and `getCatalogFacets` in parallel via `Promise.all`
- [x] 5.3 Pass `Cache-Control: public, s-maxage=60, stale-while-revalidate=300` (already present — keep)

## 6. Catalog page — filter form UI

- [x] 6.1 Render `<form method="get" action="/games">` above the results
- [x] 6.2 Add three `<select>` elements (`name="system"`, `name="genre"`, `name="year"`), each with leading `<option value="">Todos</option>` and one option per facet value; pre-select the active value
- [x] 6.3 Add hidden inputs for `view`, `sort`, `dir` (only when set) so a form submit preserves the current view/sort
- [x] 6.4 Add an "Apply" submit button (no JS)

## 7. Catalog page — view toggle UI

- [x] 7.1 Render a small `<nav>` with two links ("Grid" / "List") above the filter form
- [x] 7.2 Each link is built via `toggleViewLink`; the active link has `aria-current="page"`
- [x] 7.3 Style the toggle minimally (matches existing pagination link style)

## 8. Catalog page — grid view

- [x] 8.1 Keep the existing `<div class="grid">` of `<GameCard>`s when `view === 'grid'`
- [x] 8.2 No sort UI is rendered in grid mode (spec Decision 3 + scenario "Sort controls are absent in grid view")

## 9. Catalog page — list view

- [x] 9.1 When `view === 'list'`, render a `<table>` instead of the grid, with 7 columns: Title, System, Genre, Year, Developer, Emulator, Played on
- [x] 9.2 Each header is a clickable `<a>` built via `nextSortLink`; the currently sorted column gets `aria-sort="ascending"` / `"descending"` and an arrow indicator (▲/▼)
- [x] 9.3 Each row renders the 7 fields; null values render as `—`; the title cell is a link to `/games/[slug]`
- [x] 9.4 Wrap the table in a `<div class="table-wrap">` with `overflow-x: auto` for narrow screens
- [x] 9.5 Audit the rendered HTML: 0 occurrences of `rom_path` values

## 10. Pagination

- [x] 10.1 Update the Previous/Next links to build URLs via `buildCatalogUrl` instead of the hardcoded `/games?page=N`
- [x] 10.2 Verify the active filters, view, sort, and dir are all preserved in the link URLs

## 11. Local verification (wrangler dev)

- [x] 11.1 `npm run build` passes with no Astro/TS errors
- [x] 11.2 Start `wrangler dev`; `/games` defaults to grid view with rows ordered `system, title`
- [x] 11.3 `/games?system=SNES` → grid only shows SNES games; system dropdown has "SNES" selected
- [x] 11.4 `/games?system=SNES&genre=RPG&year=1991` → grid shows only SNES RPGs from 1991 (or empty state if none)
- [x] 11.5 System/genre/year dropdowns contain ONLY values present in the seed (no hardcoded options); year list is newest-first
- [x] 11.6 `/games?view=list` → renders a table with 7 columns; first column header indicates "Title ASC"
- [x] 11.7 Click `Year` header → URL becomes `/games?view=list&sort=release_year&dir=asc`; rows sorted ascending by year
- [x] 11.8 Click `Year` header again → URL becomes `&dir=desc`; rows sorted descending
- [x] 11.9 Click `Played on` header → `sort=host_machine`; rows ordered by host_machine
- [x] 11.10 `/games?view=cards` (invalid) → falls back to grid silently
- [x] 11.11 `/games?view=list&sort=description` (not in allowlist) → falls back to `title ASC` silently
- [x] 11.12 `/games?view=grid&sort=year&dir=desc` → grid view ignores sort/dir, uses fixed `system, title`
- [x] 11.13 `/games?system=SNES&page=2` → Next link preserves system filter
- [x] 11.14 Submitting the filter form when on `?page=4` resets the URL to page 1 (no `page` or `page=1`)
- [x] 11.15 `rom_path` does not appear anywhere in the HTML of `/games?view=list` (grep test)

## 12. Docs

- [x] 12.1 Update `README.md` — note the new `/games` filters, view toggle, and list-view sorting; document the 7 sortable columns
- [x] 12.2 Update `DEPLOY.md` — add migration `004` to the remote-migration step list
- [x] 12.3 Update `openspec/project.md` if the data-model or query architecture summary needs adjusting (likely just a one-line addition under "consultas")

## 13. Validate & archive

- [x] 13.1 Run `npx openspec validate add-catalog-filters-and-list-view --strict` and resolve any errors
- [x] 13.2 `npx wrangler deploy --dry-run` to confirm the deploy bundle still builds
- [x] 13.3 Mark all checkboxes `[x]` once verified
- [x] 13.4 `npx openspec archive add-catalog-filters-and-list-view --yes` (watch for the MODIFIED header-mismatch error pattern from v2/v3)
