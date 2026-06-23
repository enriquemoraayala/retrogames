## Context

Greenfield Astro project targeting Cloudflare Workers. The data source is a Cloudflare
D1 database (SQLite). There is no existing frontend. The primary design constraints are:
edge-only deployment (no Node.js server), SQLite query semantics, and Astro's hybrid
rendering model (SSG + SSR).

## Goals / Non-Goals

**Goals:**
- Deploy a working catalog + search + detail experience on Cloudflare Workers.
- Keep local development reproducible via `wrangler dev` without cloud credentials.
- Define a D1 `games` table schema that supports all v1 search axes efficiently.
- Make static pages fast (SSG) and dynamic pages correct (SSR).

**Non-Goals:**
- User authentication or personalization.
- Admin / CRUD interface.
- R2 image hosting (wired up optionally; not required for v1).
- Full-text search engine (FTS5 via SQLite is acceptable but not mandatory in v1).

## Decisions

### D1: `games` table schema

```sql
CREATE TABLE IF NOT EXISTS games (
  id          INTEGER PRIMARY KEY AUTOINCREMENT,
  slug        TEXT    NOT NULL UNIQUE,
  title       TEXT    NOT NULL,
  platform    TEXT    NOT NULL,
  year        INTEGER NOT NULL,
  genre       TEXT    NOT NULL,
  developer   TEXT,
  description TEXT,
  cover_url   TEXT,
  created_at  TEXT    NOT NULL DEFAULT (datetime('now'))
);

-- Search indices
CREATE INDEX IF NOT EXISTS idx_games_title    ON games(title COLLATE NOCASE);
CREATE INDEX IF NOT EXISTS idx_games_platform ON games(platform);
CREATE INDEX IF NOT EXISTS idx_games_year     ON games(year);
CREATE INDEX IF NOT EXISTS idx_games_genre    ON games(genre);
```

**Rationale**: Flat table is sufficient for v1 scope. `slug` is the stable URL key.
`COLLATE NOCASE` on title enables case-insensitive LIKE queries without FTS5.
Separate indices for platform/year/genre allow efficient filtering for each search axis.

**Alternative considered**: FTS5 virtual table. Rejected for v1 — adds migration
complexity; standard LIKE with indices is fast enough for a small catalog.

### Rendering strategy

| Route | Mode | Reason |
|---|---|---|
| `/` | SSG | Static landing, no D1 needed |
| `/catalog` | SSR (all pages) | Astro/Cloudflare cannot mix SSG + dynamic query-string pagination on one path; SSR keeps semantics correct |
| `/games/[slug]` | SSR | Per-game data lives in D1 |
| `/api/search` | SSR (API route) | Parametric D1 query |

**Rationale**: We initially considered making `/catalog?page=1` SSG and `?page>1` SSR,
but Astro evaluates `prerender` per-route (not per query-string) — making the route
static would freeze ALL paginated pages at build time. SSR for the whole route is the
correct choice; Cloudflare's edge cache (via `Cache-Control: public, s-maxage=...`)
provides the equivalent "static first page" benefit without the architectural mismatch.

### Search API contract

`GET /api/search?title=&platform=&year=&genre=&page=1&limit=20`

All parameters optional. Returns JSON:
```json
{
  "results": [ { "id", "slug", "title", "platform", "year", "genre", "cover_url" } ],
  "total": 0,
  "page": 1,
  "limit": 20
}
```

SQL: parameterized `WHERE` clauses with `AND`, `LIKE` for title, `=` for the rest.

### D1 access pattern

Access D1 exclusively through `Astro.locals.runtime.env.DB` in `.astro` files and
API routes. Wrap queries in thin TypeScript functions in `src/lib/db.ts` — never
inline raw SQL in components.

## Risks / Trade-offs

- **D1 cold start latency** → Mitigation: SSG for catalog first page reduces D1 hits.
- **LIKE '%query%' full-table scan on large datasets** → Mitigation: Acceptable for
  v1 catalog size; add FTS5 in v2 if needed.
- **wrangler.toml D1 binding must match deployed DB ID** → Mitigation: Document the
  one-time `wrangler d1 create` step clearly in tasks.

## Migration Plan

1. `wrangler d1 create retrogames-db` → copy DB ID to `wrangler.toml`.
2. Apply schema: `wrangler d1 execute retrogames-db --file db/migrations/001_init.sql`.
3. Seed data: `wrangler d1 execute retrogames-db --file db/seed.sql`.
4. Local dev: `wrangler dev` (uses local D1 replica automatically).
5. Deploy: `wrangler deploy`.

Rollback: D1 has no built-in rollback; keep migration files idempotent (`IF NOT EXISTS`).

## Open Questions

- Cover image source: placeholder URLs in seed data for now; R2 integration deferred.
- Pagination UX: simple prev/next links (no infinite scroll) for v1 simplicity.
