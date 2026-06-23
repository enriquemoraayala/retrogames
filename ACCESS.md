# Cloudflare Access — Configuration Guide

> The Retrogames app is **private by default**. The Worker code does not
> implement any authentication; access control happens at the edge, via
> Cloudflare Access (Zero Trust).
>
> This document describes how to set up Access in the Cloudflare dashboard so
> that only the owner can reach anything beyond the public landing page.

## Why Access?

The application has a single intended user (the owner). The chosen pattern is:

- **Public surface** = `/` (the landing) + the static assets the landing
  needs to render (hero image, Astro-generated CSS/JS, favicon, robots).
- **Owner-only** = everything else (`/games`, `/games/[slug]`, `/search`,
  `/api/search`, the legacy `/catalog` redirect, and any future route).

Cloudflare Access intercepts every request to the protected paths *before* the
Worker runs, presents its own hosted login page to unauthenticated visitors,
and then forwards the original request when the visitor proves they own an
allow-listed identity (e.g. an email address).

The Worker never sees passwords, never issues cookies for authentication, and
never has to know who the user is. The "Entrar" button on the landing is just
an anchor (`<a href="/games">`) — the click triggers Access because `/games`
happens to be a protected path.

## Prerequisites

- A Cloudflare account with **Zero Trust** enabled (free tier covers single-
  user use).
- The domain that will serve the Worker (e.g. `retrogames.example.com`) must be
  onboarded to Cloudflare DNS. **Access does not protect the default
  `*.workers.dev` hostname** — see the [workers.dev caveat](#workersdev-caveat)
  section below.
- The Worker bound to the custom domain via either:
  - `wrangler.toml` `routes` block, or
  - the **Workers > <worker-name> > Settings > Triggers** UI in the Cloudflare
    dashboard.

## Step 1 — Create the self-hosted application

In the Cloudflare dashboard:

1. **Zero Trust** > **Access** > **Applications** > **Add an application**.
2. Choose **Self-hosted**.
3. Configure:
   - **Application name**: `Retrogames`
   - **Session duration**: `24 hours` (sensible default; pick what suits you)
   - **Application domain**: the exact host the Worker is bound to
     (e.g. `retrogames.example.com`). Use one application per host.
   - **Path**: leave blank — paths are scoped per policy below.
4. Save and continue to the policies step.

## Step 2 — Bypass policy (public landing + assets)

Create the **Bypass** policy first. Policy precedence in Access is by order in
the list — Bypass must come *before* Allow so the landing is reachable without
prompting.

- **Policy name**: `public-landing`
- **Action**: `Bypass`
- **Include rule**: `Everyone`
- **Additional rules**: leave empty
- **Session duration**: N/A (Bypass doesn't issue a session)

In the **Path** matcher of this policy, add the following entries (each is its
own row in the Access dashboard — use the *exact* paths/prefixes shown):

| Type | Value | Why |
|---|---|---|
| Exact | `/` | The landing page itself |
| Prefix | `/hero-megadrive.` | Hero image (any extension) |
| Prefix | `/_astro/` | Astro-generated CSS/JS chunks the landing needs |
| Prefix | `/favicon.` | Conventional, cheap to include |
| Exact | `/robots.txt` | If you add one later, prevent it from prompting login |

> ⚠️  Keep the bypass list **as small as it can be**. Every entry here is a
> public surface. Audit it after every change to the landing.

## Step 3 — Allow policy (owner-only, everything else)

Create the **Allow** policy below the Bypass policy.

- **Policy name**: `owner-only`
- **Action**: `Allow`
- **Include rule**: `Emails` → `<your-owner-email@example.com>`
- **Path**: leave blank — this policy then applies to everything not matched
  by `public-landing` above.
- **Session duration**: same as the application default.

> If you ever need to grant temporary access to a friend, add their email here
> rather than disabling the policy. Remove them when done.

## Step 4 — Identity provider

In **Zero Trust** > **Settings** > **Authentication** > **Login methods**.

The lowest-friction default is **One-time PIN**: visitors type their email and
Cloudflare emails them a numeric code. No accounts, no secrets in the repo, no
OAuth app to register. Recommended for solo use.

If you'd prefer Google or GitHub:

1. Enable the corresponding login method in the panel.
2. Register an OAuth application on the provider side per Cloudflare's
   documentation.
3. Replace `One-time PIN` in the application's *Identity providers* list with
   your chosen method.

**Rotation**: changing the identity provider in the dashboard does NOT
invalidate existing sessions until they expire (per the application's session
duration). The next login uses the new provider.

## Step 5 — Verification checklist (run this from an incognito browser)

After deploying the Worker and configuring Access, open a fresh incognito
window so you have no Access cookie, then:

| URL | Expected behaviour |
|---|---|
| `https://<domain>/` | Renders the landing immediately. **No login prompt.** |
| `https://<domain>/hero-megadrive.svg` | Returns the SVG, 200, no login prompt |
| `https://<domain>/_astro/<any-chunk>.css` | Returns CSS, 200, no login prompt |
| `https://<domain>/games` | Redirects to the Access login page |
| `https://<domain>/games/sonic-the-hedgehog-2` | Access login page |
| `https://<domain>/search` | Access login page |
| `https://<domain>/api/search?title=mario` | Access challenge (HTML or 401, not JSON) |
| `https://<domain>/catalog` | Access login → then 301 to `/games` |

Then authenticate with the owner email. Re-test the protected URLs — they
should now render normally.

**Bypass audit**: fetch every path in the Bypass policy from incognito and
confirm the response is the expected asset (not an HTML page from a route the
bypass accidentally matched). Re-run after any landing-page change.

## workers.dev caveat

Access policies are attached to **custom domains and routes**. They do **not**
apply to the default `<worker-name>.<account>.workers.dev` URL Cloudflare
provisions automatically.

Two options:

1. **Disable the workers.dev URL** in the Workers dashboard
   (**Workers > <worker> > Settings > Triggers > workers.dev** → toggle off).
   This is the safest choice; it eliminates the public bypass.
2. **Treat the workers.dev URL as public** and never reference it from
   anywhere. Document the risk.

This repo recommends option 1.

## No secrets in the repository

Nothing in `ACCESS.md`, `wrangler.toml`, or the codebase should contain:

- Your owner email (the spec calls it out as an example, but you customise it
  in the dashboard, not in code).
- OAuth client secrets, Cloudflare API tokens, identity-provider credentials.
- Service-token secrets for programmatic access (we don't use them in v3).

All of those live exclusively in the Cloudflare Zero Trust dashboard. If you
later automate Access policy management via Terraform or the API, store the
API token via `wrangler secret put` (for Workers) or in your CI's secret
store — never in tracked files.

## Local development

`wrangler dev` runs the Worker locally on `http://localhost:8788` with **no
Access in front**. Every route is reachable unauthenticated during local dev.

That is by design — Access is an edge product and cannot be emulated by
Wrangler. The privacy boundary is verified post-deploy using the checklist
above. Treat local dev as "logged in as owner".

## Rollback

If the Access configuration becomes a problem and you need to make the app
reachable again:

- **Soft rollback**: in **Zero Trust > Applications**, edit the application
  and disable it. The Worker is then reachable to anyone on the custom domain.
- **Hard rollback**: delete the application entirely.

Either way, the *codebase* needs no rollback — there is no Access code in it.
