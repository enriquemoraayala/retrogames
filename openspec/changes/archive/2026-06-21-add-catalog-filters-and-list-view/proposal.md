## Why

The current `/games` catalog only paginates: there is no way to narrow it down by
`system`, `genre`, or `release_year` directly from the catalog. The only filtering
surface today is `/search`, which is a separate page with text inputs. That makes
exploring "what Mega Drive RPGs do I have?" needlessly multi-step, and it also
hides the fact that some metadata columns have a small, finite set of real values
(perfect for dropdowns). On top of that, the catalog renders as a grid of cards
only — fine for browsing covers, but useless when I want to scan dozens of titles
by emulator or host_machine and sort by year. v4 fixes both: dropdown filters
populated from the actual DISTINCT values in D1, plus an alternative list view
with per-column server-side sorting, all reflected in the URL so a filtered view
is shareable and reloadable.

## What Changes

- **ADDED**: Dropdown filters on `/games` for `system`, `genre`, and `release_year`.
  Options are derived from `SELECT DISTINCT <col> FROM games`, so the dropdowns
  never list a value that has zero matches. Each select includes a "Todos" option.
- **ADDED**: A view toggle on `/games` between **grid** (current card layout) and
  **list** (table, one row per game). The active mode is part of the URL
  (`?view=list` or `?view=grid`, default `grid`).
- **ADDED**: A fixed server-side ordering for the **grid** view: `system ASC` then
  `title ASC` (case-insensitive). Not user-configurable. This replaces today's
  default ordering of `title ASC` only.
- **ADDED**: Per-column server-side sorting in the **list** view. Clicking a column
  header toggles ascending/descending on that column. Sort field and direction are
  encoded in the URL (`?sort=<col>&dir=asc|desc`). Sortable columns: title, system,
  genre, release_year, developer, emulator, host_machine.
- **ADDED**: All catalog state — filters, view mode, sort field/direction, page —
  is serialized to the querystring. Reloading the URL yields the same view; the
  "Next/Previous" pagination links preserve all of it.
- **MODIFIED**: The existing catalog requirement "Catalog displays paginated list
  of games" is updated so that its scenarios reflect the new default ordering
  (`system, title`) and the fact that the catalog query now honors optional
  filter parameters in the URL.
- **NOT changed**: `/api/search` and `/search` keep their current contract. The
  catalog page uses the same underlying `searchGames`/`getCatalogGames` query
  layer, but no new public query parameters are introduced on the JSON API.
- **NOT changed**: The Cloudflare Access privacy boundary. `/games` is still
  behind Access; this change runs entirely inside the protected area.

## Capabilities

### New Capabilities

None. All the new behaviour (filters, view toggle, list sorting, URL state) lives
on the existing `game-catalog` capability — it's all "more of what the catalog
does", not a new surface.

### Modified Capabilities

- `game-catalog`: Extend the catalog spec with new requirements for dropdown
  filters, the grid/list view toggle, the grid's fixed `system+title` ordering,
  the list view's per-column server-side sorting, and the requirement that all
  catalog state (filters, view, sort, page) is reflected in the URL. The
  existing "Catalog displays paginated list of games" requirement is modified
  so that its default-ordering scenario reads `system, title` instead of `title`.

## Impact

- **Code**:
  - `src/lib/db.ts` — new `getCatalogFacets(db)` returning `{ systems, genres, years }`
    via three small DISTINCT queries (all run in parallel). Extend the catalog
    query path so it accepts `view` (`grid` | `list`), `sort`, and `dir`, with
    server-side allowlist validation; grid view ignores `sort`/`dir` and uses the
    fixed `system, title` ordering.
  - `src/lib/types.ts` — new `CatalogView`, `CatalogSort`, `CatalogFacets` types.
  - `src/pages/games/index.astro` — render filter form (3 `<select>` with a
    "Todos" option), view toggle, and the list table with sortable headers.
  - Small helper for building URLs that preserve filters + view + sort + page.
- **D1 schema**: No new columns. Indexes already exist for `system`, `release_year`,
  `genre`, `developer`, `host_machine`, and `title COLLATE NOCASE`. Only `emulator`
  lacks an index and is used as a sort key in list view — add `idx_games_emulator`
  in a small migration (`004_emulator_index.sql`) so list sorting by emulator
  doesn't fall to a full table scan.
- **API contracts**: `/api/search` JSON shape is unchanged. The catalog page now
  accepts `?system=`, `?genre=`, `?year=`, `?view=`, `?sort=`, `?dir=` in addition
  to `?page=`.
- **Spec history**: 1 MODIFIED capability (`game-catalog`). No new specs, no
  removed requirements. The MODIFIED requirement's title is kept verbatim from
  the canonical spec so `openspec archive` can locate it (v2/v3 gotcha).
- **No impact** on landing page, Access policies, `host_machine` column, search
  page, search API, or detail page.
