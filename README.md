# 🕹️ Retrogames

A full-stack Astro + Cloudflare Workers app to browse a curated catalog of classic
retro video games. Backed by Cloudflare D1 (SQLite).

## Stack

- [Astro 5](https://astro.build/) with [`@astrojs/cloudflare`](https://docs.astro.build/en/guides/integrations-guide/cloudflare/)
- [Cloudflare Workers](https://workers.cloudflare.com/) + [D1](https://developers.cloudflare.com/d1/) (SQLite)
- TypeScript strict, no ORM (raw parameterized D1 queries)

## Quick start (local dev)

```bash
npm install
npm run db:migrate:local   # apply schema to local D1 replica
npm run db:seed:local      # load 24 example games
npm run dev                # wrangler dev — http://localhost:8787
```

Open <http://localhost:8787/>.

## Privacy model

The app is **private by default**. Only the landing (`/`) and its static
assets are publicly reachable; everything else is behind **Cloudflare Access**
(Zero Trust), allow-listed to the owner's email only.

| Surface | Visibility |
|---|---|
| `/`, hero asset, `/_astro/*`, favicon, robots | **Public** |
| `/games`, `/games/[slug]`, `/search`, `/api/search`, `/catalog` (legacy) | **Owner-only (Access)** |

The Worker contains **no** authentication code — Access intercepts protected
requests at the edge before the Worker runs. See [ACCESS.md](./ACCESS.md) for
full setup.

> ⚠️  `wrangler dev` runs unauthenticated. The privacy boundary is only
> enforced post-deploy on a custom domain. Treat local dev as "logged in".

## Pages & endpoints

| Path | Description | Visibility |
|---|---|---|
| `/` | Landing with Mega Drive hero + "Entrar" CTA (SSG) | Public |
| `/games?page=N` | Paginated catalog (SSR, edge-cached 60s) — renamed from `/catalog` in v3. Supports dropdown filters (`system`, `genre`, `year`), grid/list `view`, and per-column `sort`/`dir` in list view. | Owner-only |
| `/catalog` | 301 → `/games` (legacy redirect) | Owner-only |
| `/games/[slug]` | Game detail (SSR, 404 on unknown slug) | Owner-only |
| `/search?title=&system=&year=&developer=&genre=&host_machine=&page=` | Search page with URL-state-driven filters (SSR) | Owner-only |
| `/api/search?title=&system=&year=&developer=&genre=&host_machine=&page=&limit=` | JSON search API (SSR) | Owner-only |

`rom_path` is an internal field and is never exposed in any HTML or JSON
response — this is enforced at compile time by the `PublicGame = Omit<Game,
'rom_path'>` type in `src/lib/types.ts`.

## Database

Schema: `db/migrations/001_init.sql` + `db/migrations/002_metadata.sql` +
`db/migrations/003_host_machine.sql` + `db/migrations/004_emulator_index.sql` —
one `games` table with columns `title`, `slug`, `system`, `release_year`,
`genre`, `developer`, `description`, `cover_url`, `emulator`, `rom_path`,
`host_machine`. Search indices on `title`, `system`, `release_year`,
`developer`, `genre`, `emulator`, `host_machine`.

Seed: `db/seed.sql` — 24 idempotent inserts (`INSERT OR IGNORE`) including at
least one Mega Drive title with all metadata fields populated (including
`host_machine`).

Recommended canonical `host_machine` values (keeps search results clean):
`"Steam Deck"`, `"PC del salón"`, `"Raspberry Pi 4"`, `"Arcade cabinet"`.

## Catalog filters, view toggle, and sorting (v4)

The `/games` page is the main browsing surface:

- **Dropdown filters** for `system`, `genre`, and `year`. Options are populated
  live from `SELECT DISTINCT` in D1 (no hardcoded enums). Each has a "Todos"
  option that disables that filter. Filters combine with AND semantics.
- **View toggle** between **grid** (cards, default) and **list** (table).
  The active mode is in the URL as `?view=grid|list`.
- **Grid view** has a fixed sort: `system ASC`, then `title ASC`. Not
  user-configurable.
- **List view** is sortable per column — clicking a header toggles asc/desc.
  Sortable columns: `title`, `system`, `genre`, `release_year`, `developer`,
  `emulator`, `host_machine`. The active sort is in the URL as `?sort=&dir=`.
- All catalog state — filters, view, sort, page — round-trips on URL reload.
- The JSON API at `/api/search` is unchanged; v4 lives only on the catalog page.

## Landing hero image

The landing page hero lives at `public/hero-megadrive.svg` — a hand-drawn,
non-infringing SVG. To swap it, replace the file in place (or change the `src`
in `src/pages/index.astro`). See [DEPLOY.md](./DEPLOY.md#replacing-the-landing-hero-image).

If you rename the file, also update the Access **Bypass policy** in
[ACCESS.md](./ACCESS.md) so the new filename stays publicly reachable.

## Deploy to Cloudflare

See [DEPLOY.md](./DEPLOY.md) for the deploy sequence and
[ACCESS.md](./ACCESS.md) for Zero Trust configuration.

## OpenSpec

This project is developed via the [OpenSpec](https://github.com/openspec-dev/openspec)
spec-driven workflow. Active and archived changes live under `openspec/`.
