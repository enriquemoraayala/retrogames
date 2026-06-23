# Retrogames — Project Context

## Goal

Full-stack frontend to browse a retro-games database, with search, paginated catalog,
and per-game detail pages. Deployable on Cloudflare.

## Stack

| Layer | Technology | Version |
|---|---|---|
| Framework | Astro | ^5.x |
| Cloudflare adapter | @astrojs/cloudflare | ^12.x |
| Runtime | Cloudflare Workers | (latest via Wrangler) |
| Database | Cloudflare D1 (SQLite) | — |
| Object storage | Cloudflare R2 (images, optional) | — |
| Local dev / deploy | Wrangler CLI | ^4.x |
| Language | TypeScript (strict) | ^5.x |
| Node compatibility | `nodejs_compat` flag enabled in wrangler.toml | — |

## Architecture

```
Browser
  │
  ▼
Cloudflare Access (Zero Trust)
  │  ├─ Bypass: /, /hero-megadrive.svg, /_astro/*, /favicon.*, /robots.txt
  │  └─ Allow:  owner email only → everything else
  ▼
Cloudflare Workers (Astro SSR edge runtime)
  │
  ├─▶ Static pages   (pre-rendered at build time)
  │     / (landing — public; "Entrar" → /games)
  │
  ├─▶ SSR pages      (rendered on request, owner-only)
  │     /games              — paginated catalog (renamed from /catalog)
  │     /games/[slug]       — game detail
  │     /search             — URL-state filter UI
  │     /catalog            — 301 → /games (legacy)
  │
  └─▶ API endpoints  (Astro API routes → Workers, owner-only)
        /api/search        — search by title / system / year / developer / genre / host_machine
          └─▶ D1 binding (games table)

R2 (optional): cover images served via public bucket URL
```

### Rendering strategy

| Route | Visibility | Strategy | Rationale |
|---|---|---|---|
| `/` (landing) | **Public** | SSG | Splash only — hero + "Entrar" CTA, no D1 |
| `/games` | Owner-only (Access) | SSR + edge cache | Paginated D1 query; renamed from `/catalog`. v4 adds dropdown filters (`system`/`genre`/`year` from `SELECT DISTINCT`), grid/list `view` toggle, and per-column server-side `sort`/`dir` (list view only). |
| `/catalog` | Owner-only (Access) | SSR (redirect) | HTTP 301 to `/games` (legacy compat) |
| `/search` | Owner-only (Access) | SSR | URL-state-driven filters |
| `/games/[slug]` | Owner-only (Access) | SSR | Dynamic detail from D1 |
| `/api/search` | Owner-only (Access) | SSR (API route) | Parametric query against D1 |

## Privacy model

The app is **private by default**. Cloudflare Access (Zero Trust) sits between
the public internet and the Worker and enforces a Bypass + Allow policy pair:

- **Bypass (public)**: `/` and the static assets the landing needs to render
  (`/hero-megadrive.svg`, `/_astro/*`, `/favicon.*`, `/robots.txt`).
- **Allow (owner-only)**: the owner's email, for everything else (`/*`).

Authentication is performed entirely by Access — there is **no login form, no
session middleware, and no password handling in the Worker**. The "Entrar" CTA
on the landing is just an anchor to `/games`; Access intercepts the request and
serves the hosted login page. Provisioning details and verification checklists
live in `ACCESS.md`. The default `*.workers.dev` URL is **not** protected by
Access; only a custom domain bound to the Worker is.


## Standards & Conventions

- **TypeScript strict mode** everywhere (`"strict": true` in tsconfig).
- **Astro components** (`.astro`) for UI; plain TypeScript for business logic and D1 queries.
- **D1 access** only through `Astro.locals.runtime.env.DB` (Workers binding), never via
  raw `fetch` or external HTTP.
- **Wrangler** is the single tool for local dev (`wrangler dev`) and production deploy
  (`wrangler deploy`). No Vercel, no Netlify.
- **No ORM** — raw D1 SQL queries with parameterized statements.
- **Slug** is a URL-safe, lowercase, hyphenated identifier derived from the game title.
- Environment / secrets managed via `wrangler secret` or `.dev.vars` locally; never
  committed to the repo.

## D1 Database

- Database name: `retrogames-db`
- Binding name in wrangler.toml: `DB`
- Primary table: `games`
- Migrations live in `db/migrations/` (applied in numeric order); seed in `db/seed.sql`

### `games` columns

| Column | Type | Nullable | Notes |
|---|---|---|---|
| `id` | INTEGER | no | PK autoincrement |
| `slug` | TEXT | no | UNIQUE; URL-safe identifier |
| `title` | TEXT | no |  |
| `system` | TEXT | no | Original platform (e.g. "Mega Drive"). Renamed from `platform` in change `add-game-metadata-and-search`. |
| `release_year` | INTEGER | no | Renamed from `year` in the same change. |
| `genre` | TEXT | no |  |
| `developer` | TEXT | yes | Studio that made the game. |
| `description` | TEXT | yes |  |
| `cover_url` | TEXT | yes |  |
| `emulator` | TEXT | yes | Program used to run the ROM (e.g. "RetroArch"). Public — shown on detail page. |
| `rom_path` | TEXT | yes | Local filesystem path to the ROM. **Server-side only — never rendered or returned by any public-facing query / API response.** |
| `host_machine` | TEXT | yes | Physical device on which the owner plays this game (e.g. "Steam Deck"). Public (shown on detail page) — added in change `add-private-access-and-host-machine`. |
| `created_at` | TEXT | no | Default `datetime('now')` |

Indices: `idx_games_title (COLLATE NOCASE)`, `idx_games_system`, `idx_games_release_year`, `idx_games_genre`, `idx_games_developer`, `idx_games_host_machine`, `idx_games_emulator` (added in `add-catalog-filters-and-list-view` so the catalog list view can sort by `emulator` without a table scan).

## v1 Scope

- Paginated catalog of games.
- Search by title, system, release year, developer, genre.
- Detail page at `/games/[slug]` (no `rom_path` exposed).
- Landing page at `/` with hero asset.
- `games` D1 table + seed data (~20 example rows, including a Mega Drive entry with full metadata).
- `wrangler.toml` with D1 binding for reproducible deploys.

## Out of Scope (v1)

- User authentication / favorites.
- Admin CRUD interface.
- R2 image hosting (listed as optional).
- Internationalization.
