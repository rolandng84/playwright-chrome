# playwright-chrome

Reusable Docker image with Playwright + Google Chrome for remote browser testing.

**Status:** Maintenance — deployed at https://playwright.rolandng.io
**Stack:** Docker (Microsoft Playwright base image + Google Chrome)
**Ports:** none allocated; exposes the Playwright server WebSocket endpoint
**Deploy:** Coolify, pinned to the Playwright release tag (currently v1.58.2)
**Remote:** rolandng84/playwright-chrome (main)

> Note: this is a browser-server sidecar, not a website. `https://playwright.rolandng.io/`
> returns 404 by design — connect test runners to the `ws://` endpoint instead.

## What This Is

A pre-built Docker image based on Microsoft's official Playwright image with Google Chrome added. Runs `npx playwright run-server` to provide a WebSocket endpoint that test runners can connect to.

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
    image: ghcr.io/rolandng84/playwright-chrome:v1.58.2
    restart: unless-stopped
```

### Standalone

```bash
docker run -p 3000:3000 --rm ghcr.io/rolandng84/playwright-chrome:v1.58.2
```

Then connect from your test runner:

```bash
PW_TEST_CONNECT_WS_ENDPOINT=ws://localhost:3000/ npx playwright test
```

## Version Sync

The image tag must match your project's `@playwright/test` version. When upgrading Playwright in your project, also update the sidecar image tag.

| Image Tag | Playwright Version | Base Image |
|---|---|---|
| `v1.58.2` | 1.58.2 | `mcr.microsoft.com/playwright:v1.58.2-noble` |

## Building Locally

```bash
docker build -t playwright-chrome .
```

## Releasing

Push a version tag to trigger the GitHub Action:

```bash
git tag v1.58.2
git push origin v1.58.2
```

The action builds and pushes to `ghcr.io/rolandng84/playwright-chrome:<tag>`.
