FROM mcr.microsoft.com/playwright:v1.62.1-noble

# Install Google Chrome (Playwright base only includes Chromium)
RUN npx playwright install --with-deps chrome

# Run as non-root user (provided by Playwright base image)
USER pwuser

EXPOSE 3000

CMD ["npx", "playwright", "run-server", "--port", "3000", "--host", "0.0.0.0"]
