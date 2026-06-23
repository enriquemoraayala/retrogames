# Deploy Guide

This document describes how to provision and deploy the Retrogames catalog to
Cloudflare.

## Prerequisites

- A Cloudflare account
- `wrangler` authenticated locally: `npx wrangler login`
- Dependencies installed: `npm install`

## One-time D1 setup

Create the D1 database that the Workers app will bind to:

```bash
npx wrangler d1 create retrogames-db
```

The command prints a `database_id`. Copy it into `wrangler.toml`, replacing
`REPLACE_WITH_DB_ID_FROM_WRANGLER_D1_CREATE`:

```toml
[[d1_databases]]
binding = "DB"
database_name = "retrogames-db"
database_id = "<paste-the-id-here>"
```

## Apply schema and seed (remote / production)

```bash
npm run db:migrate:remote   # chains 001_init.sql → 002_metadata.sql → 003_host_machine.sql → 004_emulator_index.sql
npm run db:seed:remote      # applies db/seed.sql (idempotent)
```

The migration script chains all four files in order:

- `001_init.sql` — idempotent (`CREATE TABLE IF NOT EXISTS`).
- `002_metadata.sql` — renames `platform`→`system` and `year`→`release_year`,
  adds `emulator` and `rom_path`. **Forward-only.** Re-running on a migrated
  database errors with `duplicate column name` / `no such column`. Harmless.
- `003_host_machine.sql` — adds the `host_machine TEXT` column and its index.
  **Forward-only.** Re-running errors with `duplicate column name`. Harmless.
- `004_emulator_index.sql` — adds `idx_games_emulator` for catalog list-view
  sorting by emulator. **Idempotent** (`CREATE INDEX IF NOT EXISTS`).

### Migration rollback (002 / 003 / 004)

D1 has no built-in rollback. To revert manually:

```bash
# Roll back 004 (drops the emulator index — safe, non-destructive):
npx wrangler d1 execute retrogames-db --remote --file db/migrations/004_emulator_index_rollback.sql

# Roll back 003 (drops host_machine column + its index — DESTRUCTIVE):
npx wrangler d1 execute retrogames-db --remote --file db/migrations/003_host_machine_rollback.sql

# Roll back 002 (renames columns back, drops emulator/rom_path — DESTRUCTIVE):
npx wrangler d1 execute retrogames-db --remote --file db/migrations/002_metadata_rollback.sql
```

Apply rollbacks in reverse order of the migrations.

## Custom domain + Cloudflare Access (v3 — privacy)

The v3 change makes the app private by default. Before deploying, read
[ACCESS.md](./ACCESS.md) end-to-end and complete the Zero Trust dashboard
configuration. In short:

1. Onboard your domain to Cloudflare DNS (Access does **not** protect the
   default `*.workers.dev` URL).
2. Bind the Worker to a custom domain via `wrangler.toml` `routes` or the
   Workers > Triggers UI.
3. Create a self-hosted application + Bypass policy (landing + assets) + Allow
   policy (owner email) per `ACCESS.md`.
4. Disable the `*.workers.dev` trigger in the dashboard (recommended).
5. Verify with the incognito checklist in `ACCESS.md`.

> ⚠️  **`wrangler dev` runs unauthenticated.** Cloudflare Access cannot be
> emulated locally; the privacy boundary is only enforced post-deploy. Treat
> local dev as "logged in as owner".

## Deploy the Worker

```bash
npm run deploy
```

This runs `astro build` followed by `wrangler deploy`. Wrangler prints the
public `*.workers.dev` URL when the deploy completes — **do not** rely on it
for privacy; only the custom domain is protected by Access.

## Local development

```bash
npm run db:migrate:local     # chains 001 → 002 → 003
npm run db:seed:local
npm run dev                  # wrangler dev with local D1 replica (no Access)
```

Open the URL shown by Wrangler (typically `http://localhost:8788`).

## Replacing the landing hero image

The landing page (`/`) uses `public/hero-megadrive.svg` — a hand-drawn,
non-infringing SVG silhouette. To replace it, drop a new file at the same path
(SVG, PNG, JPG or WebP). The reference in `src/pages/index.astro` points to
`/hero-megadrive.svg`; update the `src` attribute there if you change the
filename. Do **not** commit copyrighted box art or photos of branded consoles
without verifying the licence.

If you change the filename, **also update the Access Bypass policy** so the
new asset path stays public. Otherwise the landing will fail to load styled
for unauthenticated visitors.

## Rollback (general)

D1 has no built-in rollback. Migration `001_init.sql` is idempotent (`CREATE
TABLE IF NOT EXISTS`, `CREATE INDEX IF NOT EXISTS`) and the seed uses `INSERT
OR IGNORE`, so re-running them is always safe. Migrations `002_metadata.sql`
and `003_host_machine.sql` are forward-only — see the per-migration rollback
sections above.

To roll back the Access configuration, see the "Rollback" section in
[ACCESS.md](./ACCESS.md).
