## Context

The `/games` route currently shows a paginated grid of cards, ordered by title
ascending. There are no UI filters on it; the only filtering surface is a separate
`/search` page with text inputs. Reality of the data: `system`, `genre`, and
`release_year` each hold a small enumerated set of real values (e.g. 5 systems,
~10 genres, ~30 years), which makes dropdowns the obvious affordance — and
populating them from `SELECT DISTINCT` guarantees they never show options that
yield zero results.

The catalog is also card-only. Cards are great for browsing covers but bad for
scanning rows by `emulator` or `host_machine` and sorting by year. v4 adds a
table-style "list" view alongside the existing grid.

All catalog activity stays behind Cloudflare Access; no new public surface is
introduced. All sorting is server-side (we already do SSR for `/games`, so
adding `ORDER BY <col> <dir>` is a one-line change), so the URL stays the source
of truth and the view is shareable.

**Existing query layer**: `src/lib/db.ts` already has `getGames(db, page, limit)`
and `searchGames(db, filters, page, limit)`. Both `ORDER BY title COLLATE NOCASE
ASC`. v4 needs:

- a query that takes `filters + view + sort + dir + page` and returns the right
  ordering;
- a separate query for distinct facet values.

**Existing indexes** (from migrations 001-003): `idx_games_title` (NOCASE),
`idx_games_system`, `idx_games_release_year`, `idx_games_genre`,
`idx_games_developer`, `idx_games_host_machine`. Missing: `emulator`.

## Goals / Non-Goals

**Goals:**

- `/games` is filterable by `system`, `genre`, `release_year` via dropdowns.
- Dropdown options come from the live D1 data (no hardcoded enums).
- A user can switch between grid and list views with a single click.
- List view supports per-column server-side sorting via column headers.
- Grid view has a fixed sort: `system ASC, title ASC`.
- Full URL serialization: filters + view + sort + page round-trip on reload.
- No performance regression on the catalog page (indexes back every ORDER BY).
- No new public API surface (the JSON API at `/api/search` is unchanged).

**Non-Goals:**

- Multi-value filters (e.g. "system in [SNES, Mega Drive]"). Each filter is a
  single value plus "Todos".
- Free-text search on `/games`. Title text search stays on `/search`.
- Client-side state. No React/Vue; all state is in URL + server-rendered.
- Saved searches / per-user preferences.
- Sorting the grid view by user choice. Spec mandates a fixed grid order.
- Sorting by `description`, `cover_url`, `slug`, `id`, or `rom_path`. Those are
  not part of the list-view columns.
- New columns or migrations to `games` (only an index on `emulator` is added).
- Changes to `/search`, `/api/search`, `/games/[slug]`, or the landing.

## Decisions

### Decision 1: Dropdown options come from three parallel DISTINCT queries

`getCatalogFacets(db)` runs in parallel with the catalog query and returns:

```ts
type CatalogFacets = {
  systems: string[];        // ORDER BY system COLLATE NOCASE ASC
  genres:  string[];        // ORDER BY genre  COLLATE NOCASE ASC
  years:   number[];        // ORDER BY release_year DESC (newest first)
};
```

```sql
SELECT DISTINCT system       FROM games WHERE system       IS NOT NULL ORDER BY system COLLATE NOCASE ASC;
SELECT DISTINCT genre        FROM games WHERE genre        IS NOT NULL ORDER BY genre  COLLATE NOCASE ASC;
SELECT DISTINCT release_year FROM games WHERE release_year IS NOT NULL ORDER BY release_year DESC;
```

**Rationale**: tiny result sets (single-digit to low-double-digit values),
indexed columns, sub-millisecond on D1. Cheaper than caching invalidated on
write. Three queries via `Promise.all` parallelise on the worker. Years come
back as `number[]` so JSON serialization and `<option value="1991">` work
without parseInt gymnastics.

**Alternatives rejected**:
- *Hardcoded enum tables* — defeats the spec ("opciones generadas a partir de
  los valores DISTINCT que existan realmente"). Adds a sync burden.
- *Single UNION query* — saves one round-trip but mixes column types and is
  harder to read. Negligible perf gain on D1.
- *Caching in a KV* — not worth the invalidation complexity for ~50-row
  facet tables.

### Decision 2: URL state model

```
/games
  ?system=<exact>       (filter — optional, missing means "Todos")
  &genre=<exact>        (filter — optional)
  &year=<int>           (filter — optional; integer, validated)
  &view=grid|list       (default: grid)
  &sort=<col>           (LIST view only; ignored if view=grid)
  &dir=asc|desc         (LIST view only; default asc; ignored if view=grid)
  &page=<int>           (default 1; clamped to >=1)
```

Order is canonical for shareability; missing keys default. Invalid `view`,
`sort`, `dir`, or `year` is silently coerced to the default (no 400, no
breakage) — same gentle-failure approach as the existing `?platform=`
ignored-param scenario. Invalid `page` (non-integer) follows the existing
`?page=abc` → HTTP 400 behaviour for consistency with `/api/search`. (Actually,
the current `/games?page=abc` handler returns 1 silently — see Risk 1.)

**Rationale**: lowest friction for sharing/reloading. Reflects current
`/search` conventions exactly.

### Decision 3: Grid view ordering is fixed, list view is sortable

| View | ORDER BY clause                                                       | User can change?           |
| ---- | --------------------------------------------------------------------- | -------------------------- |
| grid | `system COLLATE NOCASE ASC, title COLLATE NOCASE ASC`                 | No (spec mandate)          |
| list | `<sortCol> <dir>, title COLLATE NOCASE ASC` (tiebreaker on non-title) | Yes, via column-header click |

`title` is always the secondary key in list mode (unless `sort=title` already).
This gives stable pagination — without a deterministic tiebreaker, identical
`emulator` values would let SQLite reorder rows arbitrarily between pages.

**Allowlist for `sort`** (validated server-side):
- `title` → `title COLLATE NOCASE`
- `system` → `system COLLATE NOCASE`
- `genre` → `genre COLLATE NOCASE`
- `release_year` → `release_year`
- `developer` → `developer COLLATE NOCASE`
- `emulator` → `emulator COLLATE NOCASE`
- `host_machine` → `host_machine COLLATE NOCASE`

Anything else → fall back to `title`. `dir` not in `{asc, desc}` → `asc`.

**Rationale**: only an allowlist prevents SQL injection on the `ORDER BY`
clause (binding is not supported for column names in SQLite). It also lets us
keep `getCatalogGames()` to a single `prepare()` call.

### Decision 4: List view columns

| Column         | Visible? | Sortable? | Notes                                  |
| -------------- | -------- | --------- | -------------------------------------- |
| Title          | ✅       | ✅        | clickable → `/games/[slug]`            |
| System         | ✅       | ✅        |                                        |
| Genre          | ✅       | ✅        |                                        |
| Year           | ✅       | ✅        | `release_year` field                   |
| Developer      | ✅       | ✅        | may be null → render `—`               |
| Emulator       | ✅       | ✅        | may be null → render `—`               |
| Host machine   | ✅       | ✅        | "Played on" header; may be null → `—`  |
| Description    | ❌       | ❌        | too long for a row                     |
| Cover image    | ❌       | ❌        | grid's job                             |
| `rom_path`     | ❌       | ❌        | private — never appears in HTML        |

7 columns, 7 sortable. Single-column sort only (no multi-key UI).

### Decision 5: View toggle UI

Two small links/buttons in a `<nav role="tablist">` rendered above the
filter form:

```html
<a href="/games?view=grid&...">Grid</a>
<a href="/games?view=list&...">List</a>
```

The active link has `aria-current="page"`. Clicking either drops `sort`/`dir`
from the query string (they only make sense in list mode and starting the list
"fresh" is the friendliest behaviour). Filters and `page` are preserved.

**Rationale**: zero JS. Each link is a server-rendered URL. Falls back
gracefully if JS is disabled.

### Decision 6: Filter form UX

A `<form method="get" action="/games">` with three `<select>` elements
(`system`, `genre`, `year`) and a single "Apply" submit button. Each `<select>`
has a leading `<option value="">Todos</option>` and one option per DISTINCT
value. Empty string in `?system=` is treated the same as missing.

The form sits at the top of the catalog under the view toggle. On submit,
the browser navigates to `/games?...` with the chosen filters. `page` is NOT
included in the form (re-applying filters always resets to page 1). `view` IS
included via a hidden input so the user's current view sticks.

**Rationale**: plain GET form — Astro SSR re-renders with the new params. No
client JS. Hidden `view` input preserves the user's mode choice. `sort`/`dir`
are also preserved as hidden inputs when in list view.

**Auto-submit on change**: nice-to-have but `<select onchange="form.submit()">`
needs JS. We'll start with an explicit "Apply" button (no JS); a small
progressive-enhancement script that submits on change can come later if the
UX feels clunky.

### Decision 7: New `getCatalogGames()` instead of overloading `searchGames()`

A new helper in `src/lib/db.ts`:

```ts
getCatalogGames(db, {
  filters: { system?, genre?, year? },
  view: 'grid' | 'list',
  sort?: CatalogSortField,   // list only; ignored on grid
  dir?: 'asc' | 'desc',
  page: number,
  limit: number,
}) → Promise<PaginatedGames>
```

Internally it builds the same `WHERE` clauses as `searchGames` (subset of its
filter set: only system/genre/year). The new logic is the `ORDER BY` builder.

**Why not extend `searchGames` instead?** `searchGames` is the contract for
`/api/search` and `/search`. Adding `sort`/`dir` to it would silently expose
new behaviour on those routes, expanding the API contract. Cleaner to add a
sibling function and keep `/games`'s catalog logic local. Both functions can
share a private helper for the WHERE clause.

### Decision 8: Pagination preserves all state

A single helper `buildCatalogUrl({ filters, view, sort, dir, page })` produces
the canonical querystring used for:

- Pagination "Previous" / "Next" links
- View toggle links (with `sort`/`dir` dropped, `page` reset to 1)
- Column header links in list view (toggle direction on same column; switch
  to new column with `asc` default; reset `page` to 1)
- Form's hidden inputs for `view`, `sort`, `dir`

Applying a new filter via the form resets `page` to 1 (otherwise the user lands
on a non-existent page like `?page=5&system=PSX` when PSX only has 3 rows).

### Decision 9: Add `idx_games_emulator` in migration `004`

Migration: `db/migrations/004_emulator_index.sql` —
`CREATE INDEX IF NOT EXISTS idx_games_emulator ON games(emulator);`
Rollback: `db/migrations/004_emulator_index_rollback.sql` —
`DROP INDEX IF EXISTS idx_games_emulator;`

Without it, `ORDER BY emulator` in list view does a full table scan. With ~50
rows in dev that's invisible; on a real-world set of thousands it matters.

**Why not also index `cover_url`, `description`, `slug`?** None of them are
sort or filter targets in v4. `slug` is already implicit via the UNIQUE
constraint.

## Risks / Trade-offs

- **[Risk] `/games?page=abc` currently coerces to page 1 silently, not 400 like
  `/api/search`.** → Out of scope to "fix" — keeping the existing forgiving
  behaviour to avoid regressing scenarios from v3. The new params (`view`,
  `sort`, `dir`, `year`) follow the same forgiving model.
- **[Risk] DISTINCT facets reflect the WHOLE table, not the filtered subset.**
  Selecting "System=SNES" still shows every genre/year that any game has, not
  just the SNES subset. → Acceptable for v1; a "cascading facets" UX is
  significantly more complex (re-query on each filter change, or compute all
  pivots). Documented as a known limitation.
- **[Risk] Adding `sort=title&dir=desc` and similar bypasses tiebreaker
  stability** because the secondary key is always `title ASC`. When sorting by
  title descending, the secondary key is redundant. → Fine; tiebreaker only
  matters when the primary column has duplicates, and `title` is effectively
  unique in our seed.
- **[Risk] List view on narrow screens (mobile) overflows horizontally.** →
  Wrap the table in a `overflow-x: auto` container. Don't try responsive
  column-hiding in v4.
- **[Trade-off] No JS, no client-side sort toggle.** Each click is a full
  round-trip. → Acceptable: D1 + edge cache makes round-trips ~100ms, and we
  keep the zero-JS architecture intact (matches landing page constraints).
- **[Trade-off] Facet dropdowns can grow large if the catalog grows to
  thousands of years/genres.** → For systems/genres realistically capped at
  ~30/~20 in this lifetime. If `release_year` ever has 50+ values, swap to a
  free-text year input (still server-validated). Out of scope.
- **[Risk] MODIFIED requirement title must match the canonical header
  verbatim (v2/v3 archive gotcha).** → The single MODIFIED requirement
  ("Catalog displays paginated list of games") keeps its title; only the
  scenarios change. Verified before validation.
