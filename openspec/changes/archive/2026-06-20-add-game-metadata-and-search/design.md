## Context

The v1 catalog (`add-retro-games-catalog`) is in production. It defines a flat `games`
table with columns `id, slug, title, platform, year, genre, developer, description,
cover_url, created_at`. The search API and all pages reference these names directly.
The owner of the catalog tracks retro games as personal property — each game has a
local ROM file and is launched through a specific emulator. The current schema doesn't
capture either of those facts, and the homepage is a placeholder.

## Goals / Non-Goals

**Goals:**
- Make column names match the owner's domain language (`system`, `release_year`).
- Capture the two missing facts: which emulator runs the game, and where the ROM lives.
- Provide a real search experience: combinable filters, URL-driven state, shareable
  links, paginated results.
- Replace the placeholder homepage with a visually distinct landing.

**Non-Goals:**
- Authentication / per-user data (rom_path is global and trusted because this is a
  single-owner site).
- Full-text search (we continue with `LIKE %x%` on title plus exact filters; v1
  catalog size doesn't justify FTS5 yet).
- R2 image hosting (deferred; one static hero is sufficient for now).
- Backward compatibility for the renamed `?platform=` and any consumers — this is a
  personal project; the rename ships in lockstep.

## Decisions

### 1. Column rename strategy: ALTER, not recreate

```sql
ALTER TABLE games RENAME COLUMN platform TO system;
ALTER TABLE games RENAME COLUMN year     TO release_year;
ALTER TABLE games ADD  COLUMN emulator   TEXT;
ALTER TABLE games ADD  COLUMN rom_path   TEXT;
```

D1 runs modern SQLite (≥3.40), which supports `ALTER TABLE ... RENAME COLUMN` and
`ALTER TABLE ... ADD COLUMN`. **Rationale**: avoids dropping/recreating the table
and losing data; preserves the existing `id` PK sequence and any rows already in
production.

Indices need recreating (SQLite renames indexed columns inside index definitions
automatically, but our index on `games(platform)` still exists under that name —
we'll drop and recreate so the index names also match the new column names):

```sql
DROP INDEX IF EXISTS idx_games_platform;
DROP INDEX IF EXISTS idx_games_year;
CREATE INDEX IF NOT EXISTS idx_games_system       ON games(system);
CREATE INDEX IF NOT EXISTS idx_games_release_year ON games(release_year);
CREATE INDEX IF NOT EXISTS idx_games_developer    ON games(developer);
-- idx_games_title and idx_games_genre are unchanged.
```

**Alternative considered**: drop & recreate the whole table. Rejected — it requires
re-applying the seed to keep data, and SQLite's `ALTER COLUMN RENAME` is exactly
designed for this case.

### 2. Updated schema (post-migration)

| Column         | Type    | Nullable | Notes                                     |
|----------------|---------|----------|-------------------------------------------|
| id             | INTEGER | no       | PK autoincrement                          |
| slug           | TEXT    | no       | UNIQUE                                    |
| title          | TEXT    | no       |                                           |
| system         | TEXT    | no       | renamed from `platform`                   |
| release_year   | INTEGER | no       | renamed from `year`                       |
| genre          | TEXT    | no       |                                           |
| developer      | TEXT    | yes      | unchanged                                 |
| description    | TEXT    | yes      | unchanged                                 |
| cover_url      | TEXT    | yes      | unchanged                                 |
| **emulator**   | TEXT    | yes      | NEW — e.g. "RetroArch", "Kega Fusion"     |
| **rom_path**   | TEXT    | yes      | NEW — internal-only; never rendered       |
| created_at     | TEXT    | no       | unchanged                                 |

### 3. `rom_path` is server-side only

- The detail page query MAY select `rom_path` for completeness but the rendered HTML
  MUST NOT include it.
- The search API JSON response MUST NOT include `rom_path` either — the row mapper
  strips it before serialization.
- Rationale: ROM paths are filesystem paths on the owner's machine; even though this
  is a single-owner site, leaking them serves no purpose and is mildly identifying.

### 4. Search API parameter naming

| URL param      | Filters column        | Notes                                  |
|----------------|-----------------------|----------------------------------------|
| `?title=`      | `title LIKE %x%`      | unchanged                              |
| `?system=`     | `system =`            | replaces `?platform=`                  |
| `?year=`       | `release_year =`      | param name stays short (`year`) for UX |
| `?developer=`  | `developer =`         | NEW                                    |
| `?genre=`      | `genre =`             | unchanged                              |
| `?page=`       | pagination            | unchanged                              |
| `?limit=`      | pagination            | unchanged                              |

The old `?platform=` is **removed** (returns whatever empty-filter results since the
column no longer exists). We do not provide a back-compat alias; consumers update
together.

### 5. Search UI page at `/search`

- New SSR route (`prerender = false`).
- The page renders a form whose inputs are pre-populated from `Astro.url.searchParams`.
- On form submit, the page navigates with the new querystring; results are rendered
  server-side from the same `searchGames()` helper used by the API endpoint.
- The page exposes the same querystring contract as the API (so `/search?system=SNES`
  and `/api/search?system=SNES` filter identically).
- Empty state, pagination, and "share this search" support fall out naturally because
  state lives in the URL.

### 6. `/` (landing) page

- SSG (`prerender = true`).
- Hero image source: **static asset** at `public/hero-megadrive.svg` (or `.webp` if
  the owner provides one later). Served at `/hero-megadrive.svg`.
  - **Why not R2**: R2 requires a one-time bucket creation, a binding, and either a
    public bucket URL or a runtime fetch + cache layer. For one hero image, the
    operational cost outweighs the benefit. Astro's static asset pipeline cache-busts
    on content change, so updates are still painless.
  - **When to revisit R2**: as soon as we have many game cover images that should be
    user-uploadable, or if the hero needs to vary per environment.
- The owner did not provide an image yet; we ship a hand-drawn SVG placeholder of a
  Mega Drive silhouette (no copyrighted artwork). The owner can drop in a real photo
  later by replacing the file at the same path.
- Page elements: hero (background image + headline), search input that submits to
  `/search?title=...`, and a "Browse full catalog" button linking to `/catalog`.

### 7. Render strategy summary (post-change)

| Route              | Mode | Reason                                            |
|--------------------|------|---------------------------------------------------|
| `/`                | SSG  | Static landing; no D1 needed                      |
| `/catalog`         | SSR  | Paginated DB query (carried over from change 1)   |
| `/search`          | SSR  | URL-driven filter state cannot be prerendered     |
| `/games/[slug]`    | SSR  | Per-game D1 lookup                                |
| `/api/search`      | SSR  | JSON API endpoint                                 |

## Risks / Trade-offs

- **Risk**: ALTER COLUMN RENAME locks the table briefly; for a 24-row catalog this
  is negligible, but document it for future scale. → **Mitigation**: run during low
  traffic; D1's SQLite is single-writer anyway.
- **Risk**: Forgetting to strip `rom_path` from API output leaks filesystem info. →
  **Mitigation**: dedicated `toPublicGame()` mapper in `src/lib/db.ts`; types enforce
  it.
- **Risk**: Hero SVG looks like a placeholder until owner replaces it. → **Mitigation**:
  document the replacement path in README.
- **Trade-off**: Breaking the `?platform=` query string means any existing bookmarks
  to the v1 search break. Acceptable given personal project + early stage.

## Migration Plan

1. Ship `db/migrations/002_metadata.sql` (rename + add columns + reindex).
2. Apply locally: `wrangler d1 execute retrogames-db --local --file db/migrations/002_metadata.sql`.
3. Re-seed locally with the updated `db/seed.sql` (now includes `emulator`/`rom_path`
   values; `INSERT OR IGNORE` keeps existing rows so the new fields are filled via
   `UPDATE` statements at the end of the seed).
4. Deploy code, then run remote migration + remote seed: `npm run db:migrate:remote && npm run db:seed:remote`.

**Rollback**: a `db/migrations/002_metadata_rollback.sql` reverses the renames and
drops the two new columns. Idempotent (`IF EXISTS` checks). Documented in DEPLOY.md.

## Open Questions

- Should the search page have a "clear filters" button next to the form? Defaulting
  to yes (cheap UX win); will implement.
- Should `emulator` be a free-text input or a dropdown of known values? Defaulting
  to free-text in v1; can become a controlled list once we see real data.
