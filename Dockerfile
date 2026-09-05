# Two pins, and both must agree with the consumer's Playwright client
# (@playwright/test, or the `playwright` Python package):
#
#   1. The base image tag decides the browsers and system deps.
#   2. The npm package decides the run-server protocol version. The base
#      image does NOT keep the `playwright` npm package installed, so a bare
#      `npx playwright run-server` downloads the current npm release at
#      container start and serves that, whatever the tag says. This file had
#      that form until 2026-09-05; see README, Version Sync.
#
# run-server accepts a client whose major.minor matches its own and refuses
# every other with 428 Precondition Required. Keep all the numbers identical
# anyway, so there is exactly one to bump.
FROM mcr.microsoft.com/playwright:v1.62.0-noble

# Pin the server, then add Google Chrome (the base only ships Chromium)
RUN npm install -g playwright@1.62.0 \
 && playwright install --with-deps chrome

# Run as non-root user (provided by Playwright base image)
USER pwuser

EXPOSE 3000

CMD ["playwright", "run-server", "--port", "3000", "--host", "0.0.0.0"]
