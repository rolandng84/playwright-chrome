# playwright-chrome

Reusable Docker image with Playwright + Google Chrome for remote browser testing.

**Status:** Maintenance — deployed at https://playwright.rolandng.io
**Stack:** Docker (Microsoft Playwright base image + pinned `playwright` npm package + Google Chrome)
**Ports:** none allocated; exposes the Playwright server WebSocket endpoint on 3000
**Deploy:** Coolify builds this repo's Dockerfile (an Application on `main`, not a pull of the ghcr image)
**Remote:** rolandng84/playwright-chrome (main)

> Note: this is a browser-server sidecar, not a website. `https://playwright.rolandng.io/`
> returns 404 by design — connect test runners to the `wss://` endpoint instead.

## What This Is

A pre-built Docker image based on Microsoft's official Playwright image with the
`playwright` npm package pinned to the same version and Google Chrome added. Runs
`playwright run-server` to provide a WebSocket endpoint that test runners connect to.

## Usage

### As a Docker Compose sidecar

```yaml
services:
  app:
    # your app...
    environment:
      - PW_TEST_CONNECT_WS_ENDPOINT=ws://browser:3000/
    depends_on:
      - browser

  browser:
    image: ghcr.io/rolandng84/playwright-chrome:v1.62.0
    restart: unless-stopped
```

Or build it in-repo (Magpie does, as `browser/Dockerfile`): copy the Dockerfile and use
`build:` instead of `image:`. A Coolify compose deploy that pulls a tag which does not
exist fails at `up -d` after the old containers are gone, so prefer the build when the
tag has not been published yet.

### Standalone

```bash
docker run -p 3000:3000 --rm ghcr.io/rolandng84/playwright-chrome:v1.62.0
```

Then connect from your test runner:

```bash
PW_TEST_CONNECT_WS_ENDPOINT=ws://localhost:3000/ npx playwright test
```

## Version Sync

Three numbers must agree. The Dockerfile pins two of them; the consumer owns the third.

| What | Where | Today |
|---|---|---|
| Base image tag | `FROM mcr.microsoft.com/playwright:v1.62.0-noble` | 1.62.0 |
| Server package | `RUN npm install -g playwright@1.62.0` | 1.62.0 |
| Consumer client | `@playwright/test` (Node) or `playwright` (Python) | 1.62.0 |

**Why the second pin exists.** The `mcr.microsoft.com/playwright` base image ships the
browsers and their system deps but not the `playwright` npm package: it installs it, runs
`playwright install`, then deletes it. A bare `npx playwright run-server` therefore
downloads whatever npm's current release is *at container start* and serves that
protocol version, regardless of the base tag. This Dockerfile had that form until
2026-09-05. The deployed sidecar happened to serve 1.62 (its last restart predated
1.63.0, published 2026-09-04) and would have served 1.63 on the next restart; the
`v1.58.2` ghcr image, built the same way, has been serving 1.62 to swim-cams-dashboard's
1.58.2 tests, failing every run with the 428 below.

**What run-server checks.** The *major.minor* of the client's `Playwright/x.y.z` user
agent against its own (`userAgentVersionMatchesErrorMessage` in playwright-core). A
1.62.1 client connects to a 1.62.0 server; a 1.58.2 or 1.63.0 client is refused before
any browser launches:

```
HTTP/1.1 428 Precondition Required

║ Playwright version mismatch:
║   - server version: v1.62
║   - client version: v1.58
```

That response carries no headers, so **through Cloudflare (`wss://playwright.rolandng.io/`)
it arrives as `502 Bad Gateway`**. A 502 from the public endpoint means version mismatch
first and outage second. Inside a compose network (`ws://browser:3000/`) it is the 428
as written.

**Keep all three numbers identical anyway**, so there is exactly one number to bump.
Playwright's Python package stops at `.0` for most minors (1.62.0 exists, 1.62.1 does
not), so the estate-wide number follows the Python pin: **1.62.0** today, set by
Magpie's fetch worker. Move everything together when Python and `@playwright/test`
both offer the next minor.

### Image history

| Image Tag | Playwright served | Base Image | Notes |
|---|---|---|---|
| `v1.62.0` | 1.62.0, pinned | `mcr.microsoft.com/playwright:v1.62.0-noble` | current |
| `v1.58.2` | whatever npm had at container start (1.62 as of 2026-09-05) | `mcr.microsoft.com/playwright:v1.58.2-noble` | unpinned `npx`; do not use |

## ghcr.io

`ghcr.io/rolandng84/playwright-chrome` carries `v1.58.2`, `v1.62.0` and `latest`
(`latest` follows the newest tag). Consumers may pull the tag or build the Dockerfile
in-repo; both give the same image. The deployed sidecar at playwright.rolandng.io is a
Coolify build of `main`, not a pull, so it does not depend on the package at all.

## Building Locally

```bash
docker build -t playwright-chrome .
```

## Releasing

Bump both pins in the Dockerfile to the new number, commit to `main` (Coolify rebuilds
the deployed sidecar), then push a matching tag to publish the ghcr image:

```bash
git tag v1.62.0
git push origin v1.62.0
```

The action builds and pushes to `ghcr.io/rolandng84/playwright-chrome:<tag>` and `latest`.

## Verifying the served version

The gate answers before any browser launches, so the check needs only `playwright-core`:

```bash
npm i playwright-core@1.62.0
node -e "require('playwright-core').chromium.connect('wss://playwright.rolandng.io/').then(b=>{console.log('ok', b.version()); return b.close()})"
```

A client on another minor should be refused (428 direct, 502 through Cloudflare).
