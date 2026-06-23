## Context

The Retrogames Worker currently treats every page as public. Two of the existing
specs explicitly forbid leaking `rom_path`, which is a hint that this is a
single-user system — but the rest of the metadata (a person's curated taste,
where their ROMs live, which physical machines they own) is just as private and
just as exposed. The owner is the sole intended user.

The hosting target is Cloudflare. Cloudflare ships a turnkey zero-trust
authentication layer (**Cloudflare Access**) that intercepts requests at the
edge, before they reach the Worker. It is the obvious lever for "make
everything private except one page". The decision to use Access is firm and not
revisited here.

At the same time, the owner wants to record which **physical machine** they use
to play each game ("Steam Deck", "PC del salón", "Raspberry Pi 4"). This is
neither the original console (`system`) nor the emulator program (`emulator`).
Once the app is private, this metadata can live in the public-facing detail
page without leaking anything to strangers.

## Goals / Non-Goals

**Goals:**
- Make `/` (and only `/`) the public surface; everything else is owner-only.
- Use Cloudflare Access for authentication, configured via the Zero Trust
  dashboard. No auth code, no session cookies, no password handling in the
  Worker.
- Provide a "Entrar" CTA on `/` that lets the visitor trigger the Access login
  flow simply by following a link to a protected route (`/games`).
- Rename `/catalog` to `/games` to give the protected-area entry point a
  cleaner, more conventional URL — matching the existing `/games/[slug]` detail.
- Add `host_machine` as a first-class, indexed, optional column on `games` and
  surface it in search (filter) and detail (display) UIs.
- Document the Zero Trust dashboard steps reproducibly so the owner can rebuild
  the configuration from scratch.

**Non-Goals:**
- Multi-tenant or multi-user access — there is exactly one allow-listed
  identity.
- Role/permission models inside the app — Access either lets the request
  through or doesn't; the app sees an authenticated request either way.
- Building a controlled vocabulary table for `host_machine` in v3 (deferred —
  see decision 4 below).
- In-app session management, "logout" buttons, user profile pages, etc. Access
  owns all of that.
- Protecting the `*.workers.dev` fallback URL (Access only attaches to custom
  domains/routes the user wires up — documented as a caveat, not enforced in
  code).
- Locally emulating Access. `wrangler dev` runs unauthenticated; the privacy
  boundary is verified in preview/production only.

## Decisions

### Decision 1 — Route layout for public vs protected

| Path | Visibility | Notes |
|---|---|---|
| `/` | **Public (Bypass)** | Splash landing with hero + "Entrar" CTA. |
| `/hero-megadrive.svg` | **Public (Bypass)** | Static asset the landing references. |
| `/favicon.svg` (if added) | **Public (Bypass)** | Conventional, cheap to include. |
| `/_astro/*` | **Public (Bypass)** | Astro-generated static asset chunks the landing needs (CSS, hashed JS). |
| `/games` | **Protected** | Catalog (renamed from `/catalog`). |
| `/games/[slug]` | **Protected** | Detail. |
| `/search` | **Protected** | Search page. |
| `/api/search` | **Protected** | JSON search endpoint. |
| `/catalog` | **Protected (301 → `/games`)** | Backward-compat redirect; will eventually be removed. Even the redirect goes through Access. |
| `/404` | **Protected** | Astro's not-found page; behind Access is fine — no information leak. |
| `/*` (anything else) | **Protected** | Default-deny posture for future routes. |

Rationale: the **default for any new route is "behind Access"**. Only the
explicit Bypass list is public. This makes accidental leaks much less likely
than a deny-list model.

### Decision 2 — How "Entrar" actually triggers login

The button is a plain `<a href="/games">Entrar</a>`. When a public visitor
clicks it, the browser issues a request to `/games`; Access has no session
cookie for that visitor, so Access intercepts and serves its own hosted login
page; on success Access re-issues the request to the Worker, which serves
`/games`.

This means **the app contains zero authentication code** and the public landing
contains zero hints about which identity provider is in use. Replacing the
provider (One-Time PIN ↔ Google ↔ GitHub) requires no code change.

Alternative considered: build a `/login` page that POSTs credentials. Rejected:
that reinvents Access, ships secrets into the bundle, and makes the threat
model strictly worse.

### Decision 3 — Cloudflare Access configuration (documented, not codified)

Two policies on a single self-hosted application covering the apex/subdomain
that serves the Worker (e.g. `retrogames.example.com`):

1. **Bypass policy "public-landing"** (precedence 1):
   - Include rule: **Everyone**
   - Path constraint: **exact match** `/`, plus path prefix matches for
     `/hero-megadrive.svg`, `/_astro/`, `/favicon.svg`, `/robots.txt`.
   - Effect: Access lets the request through without prompting.
2. **Allow policy "owner-only"** (precedence 2, fallback):
   - Include rule: **Emails** → `<owner-email>`
   - Path constraint: **everything else** (`/*`).
   - Session duration: 24 h (default; user-tunable).

Identity provider: **One-Time PIN** is the lowest-friction default (only an
email is required). Google or GitHub OAuth may be substituted at any time via
the dashboard.

Documenting this in `ACCESS.md` rather than encoding it in `wrangler.toml` is
intentional — `wrangler` does not provision Access applications, the
`cloudflare/access` Terraform provider is out of scope for this change, and the
dashboard's wording changes faster than this repo's release cadence.

### Decision 4 — `host_machine` is free-text in v3

Two choices were on the table:

- **Free-text TEXT column.** Cheap. Owner types whatever they like.
  Misspellings happen and degrade filter quality.
- **Controlled vocabulary via a `machines` lookup table** + foreign key.
  Catches typos, enables a `<select>` UI, but doubles migration complexity and
  requires a UI to manage the machine list.

Recommendation: **free-text** in v3. Add a `CHECK` constraint or a `machines`
table in a follow-up change once the owner has settled on the canonical names
they actually use. The search filter will use case-insensitive equality (or
`LIKE %x%` if the owner asks).

The column is indexed (`idx_games_host_machine`) so the future migration to a
lookup table does not regress query performance in the interim.

### Decision 5 — `/catalog` → `/games` migration

The existing `/catalog` route is renamed. To avoid breaking any tab/bookmark
the owner already has:

- Move `src/pages/catalog.astro` to `src/pages/games/index.astro`.
- Create a tiny new `src/pages/catalog.astro` whose only job is to return
  `Astro.redirect('/games' + Astro.url.search, 301)`.
- Both routes are behind Access (the redirect runs *after* auth — Access
  doesn't care about response status, only request path).
- Drop the redirect in a future change once it has been deployed for at least
  one release cycle.

### Decision 6 — Updated `games` schema

| Column | Type | Nullable | Notes |
|---|---|---|---|
| `id` | INTEGER PK AUTOINCREMENT | no | unchanged |
| `slug` | TEXT UNIQUE NOT NULL | no | unchanged |
| `title` | TEXT NOT NULL | no | unchanged |
| `system` | TEXT NOT NULL | no | unchanged (v2 rename) |
| `release_year` | INTEGER NOT NULL | no | unchanged (v2 rename) |
| `genre` | TEXT NOT NULL | no | unchanged |
| `developer` | TEXT | yes | unchanged |
| `description` | TEXT | yes | unchanged |
| `cover_url` | TEXT | yes | unchanged |
| `emulator` | TEXT | yes | unchanged (v2) |
| `rom_path` | TEXT | yes | unchanged (v2); still server-side-only |
| **`host_machine`** | TEXT | yes | **new in v3**; physical device the owner plays this on |
| `created_at` | TEXT DEFAULT `datetime('now')` | no | unchanged |

Indices after this change: `idx_games_title (COLLATE NOCASE)`,
`idx_games_system`, `idx_games_release_year`, `idx_games_developer`,
`idx_games_genre`, **`idx_games_host_machine` (new)**.

Migration `db/migrations/003_host_machine.sql`:

```sql
ALTER TABLE games ADD COLUMN host_machine TEXT;
CREATE INDEX IF NOT EXISTS idx_games_host_machine ON games(host_machine);
```

Forward-only (D1's `ALTER ADD COLUMN` is not idempotent; re-applying errors
with "duplicate column name". Treat as harmless.) Rollback file
`003_host_machine_rollback.sql` documents `ALTER TABLE games DROP COLUMN
host_machine` for ops use.

### Decision 7 — Seed strategy

`db/seed.sql` is rewritten so every `INSERT` row has a `host_machine` value, and
trailing idempotent `UPDATE` statements backfill the column on any pre-existing
seeded rows that lack it (mirrors the v2 pattern). The Mega Drive exemplar row
(`sonic-the-hedgehog-2`) gains `host_machine = 'Steam Deck'`.

### Decision 8 — Secrets handling

No secrets enter the repo. The only credentials in play are:

- The owner's identity-provider login (Google / GitHub / email PIN) —
  consumed by Access in the browser, never seen by the Worker.
- Optional Cloudflare API token if the owner later automates Access policy via
  Terraform — out of scope here; documented as a follow-up.

`wrangler.toml` continues to reference only the D1 binding. No new
`wrangler secret put` calls are required.

### Decision 9 — Public landing without a search box

The existing landing has a hero search input that submits to `/search`. With
`/search` now protected, a public visitor pressing the button would be bounced
to the Access login — confusing UX ("why does typing 'mario' ask me to log
in?"). The form is therefore removed from the public landing; the **only**
interactive element on `/` becomes the "Entrar" CTA. The search UI lives
inside the protected area (`/games` and `/search`), where it already does.

## Risks / Trade-offs

- **Risk**: Access cannot be tested in `wrangler dev` → first verification
  happens against a preview deploy.
  **Mitigation**: Document the preview-deploy workflow in `ACCESS.md`. Add a
  manual test checklist (cold incognito hit → login flow → owner-only access).
- **Risk**: The bypass list ends up too permissive (`/_astro/*` or similar
  catches files we did not mean to share).
  **Mitigation**: After deploy, fetch every URL in the bypass list from an
  incognito session and verify the response is the expected asset (not an
  HTML page). Documented in the post-deploy checklist.
- **Risk**: Owner deploys without onboarding the domain to Cloudflare, so
  Access never engages and the app is effectively public.
  **Mitigation**: `ACCESS.md` opens with a precondition section and `DEPLOY.md`
  links there before the `wrangler deploy` step.
- **Risk**: `*.workers.dev` URL bypasses Access entirely.
  **Mitigation**: Document explicitly that the `*.workers.dev` URL must be
  treated as public; recommend disabling it in Worker settings once the custom
  route is healthy.
- **Risk**: Free-text `host_machine` collects typos → filter misses entries.
  **Mitigation**: Document recommended canonical names in `README.md`; flag the
  controlled-vocabulary follow-up.
- **Trade-off**: 301-redirecting `/catalog` keeps old links alive but adds one
  protected hop; non-owners will see the Access login instead of a clean 301.
  Acceptable — non-owners shouldn't be following internal links.

## Migration Plan

1. Land code changes (rename catalog route, add column, update UI).
2. Apply `003_host_machine.sql` to local D1 and re-seed; smoke-test.
3. Deploy Worker to preview (no Access yet) and verify `/games` works.
4. Onboard the production domain to Cloudflare (DNS) if not already.
5. In Zero Trust dashboard: create application + Bypass + Allow policies per
   `ACCESS.md`.
6. Bind the Worker to the custom domain via `wrangler.toml` `routes` or via the
   Workers dashboard.
7. From an incognito session, verify:
   - `https://<domain>/` renders without prompting.
   - `https://<domain>/games` shows the Access login.
   - After login, `/games`, `/games/[slug]`, `/search`, and `/api/search`
     respond normally.
8. Apply migration + seed to remote D1.
9. Run the bypass-list audit (Risk #2 above).

**Rollback**:
- App rollback: previous Worker version (re-deploy from git).
- Schema rollback: `003_host_machine_rollback.sql` (drops the column).
- Access rollback: delete the application in the Zero Trust dashboard (Worker
  is reachable to anyone again, which matches pre-v3 behaviour).
