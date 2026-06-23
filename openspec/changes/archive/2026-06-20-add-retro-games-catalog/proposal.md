## Why

The project has a curated SQLite database of retro games but no way to browse or search
it. A Cloudflare-native full-stack frontend will make the catalog publicly accessible,
searchable, and fast — deployed at the edge with zero server maintenance.

## What Changes

- New Astro project with `@astrojs/cloudflare` adapter targeting Cloudflare Workers.
- D1 database `retrogames-db` with a `games` table, indices, and seed data (~20 rows).
- Paginated catalog page at `/catalog`.
- Search API endpoint at `/api/search` (by title, platform, year, genre).
- Game detail page at `/games/[slug]` (SSR, data from D1).
- `wrangler.toml` with D1 binding for reproducible local dev and production deploy.

## Capabilities

### New Capabilities

- `game-catalog`: Browse all games in a paginated list with basic metadata.
- `game-search`: Filter games by title, platform, release year, and genre via API.
- `game-detail`: View full details of a single game at `/games/[slug]`.
- `d1-games-schema`: D1 table `games` definition, indices, and seed data.

### Modified Capabilities

<!-- none — this is the initial implementation -->

## Impact

- **New dependencies**: `astro`, `@astrojs/cloudflare`, `wrangler` (devDep).
- **New infra**: Cloudflare D1 database, Cloudflare Workers runtime.
- **Deploy**: `wrangler deploy` replaces any static hosting approach.
- **No breaking changes** — greenfield project.
