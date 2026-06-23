## Why

The v1 catalog (from `add-retro-games-catalog`) stores a flat set of fields and exposes a
simple search API. To make the site genuinely useful as a personal retro-gaming hub we
need (a) richer per-game metadata that reflects how the owner actually stores and plays
the games (emulator + local ROM path), (b) a real search UI driven by URL state so
results are shareable and bookmarkable, and (c) a proper landing page that introduces
the project visually rather than dropping visitors straight into the raw catalog.

## What Changes

- **Schema rename** (BREAKING for the API): `games.platform` → `games.system`,
  `games.year` → `games.release_year`. The semantics are unchanged; the names align
  with the owner's mental model.
- **New columns**: `emulator` (nullable text — e.g. "RetroArch", "Kega Fusion") and
  `rom_path` (nullable text — local filesystem path to the ROM).
- **Indices**: new index on `system`, renamed index on `release_year`, new index on
  `developer` to support the new "company" filter axis.
- **Search API**: filter parameters renamed (`?platform=` → `?system=`); the existing
  `?year=` parameter is preserved (filters on `release_year`); `?developer=` filter
  added.
- **New `/search` page** (SSR): URL-state-driven filter form with text input for
  title, dropdowns/text inputs for system, year, developer, genre; paginated results
  rendered server-side.
- **New `/` (landing) page**: full-bleed hero image of a Mega Drive, brief project
  intro, prominent search box, and a "Browse catalog" link.
- **`rom_path` is NOT shown publicly** on the detail page — internal data only.
- **`emulator` IS shown** on the detail page as a "Run with" metadata field.
- **Catalog and detail pages** updated to display the renamed columns.

## Capabilities

### New Capabilities

- `landing-page`: New homepage at `/` with hero image, search entry point, and
  navigation into the catalog.
- `search-page`: New `/search` SSR page with combinable filters reflected in the URL
  querystring and paginated results.

### Modified Capabilities

- `d1-games-schema`: column renames (`platform`→`system`, `year`→`release_year`),
  two new columns (`emulator`, `rom_path`), updated index list, updated seed
  requirements.
- `game-search`: API filter parameter renames + new `?developer=` filter.
- `game-catalog`: card displays `system` (renamed from `platform`).
- `game-detail`: shows `system` and new `emulator` field; explicitly does NOT show
  `rom_path`.

## Impact

- **Migration**: requires a D1 migration `002_metadata.sql` that renames columns and
  adds new ones. Migration is idempotent on a freshly created DB; on an existing DB
  it uses `ALTER TABLE ... RENAME COLUMN` (SQLite ≥ 3.25, supported by D1).
- **Seed**: `db/seed.sql` rewritten to use the new column names and to populate
  `emulator` / `rom_path` for every game; at least one Mega Drive entry SHALL have
  all five new/renamed fields filled in.
- **Code**: `Game` interface, `searchGames` query builder, search API route, and all
  Astro pages that reference the renamed fields must be updated. The previous
  `/catalog?platform=...` query strings become `?system=...`.
- **No new dependencies**: no R2 setup, no new npm packages — the hero image is a
  static asset under `public/`.
- **Backward compatibility**: not preserved at the API level (this is a personal
  project; consumers update in lockstep). The old `?platform=` param is removed.
