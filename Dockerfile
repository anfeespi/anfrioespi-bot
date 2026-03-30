FROM node:22-slim

# Install system dependencies, GitHub CLI, and Chromium
RUN apt-get update && apt-get install -y --fix-missing git curl gettext-base jq \
    chromium \
    && curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg | dd of=/usr/share/keyrings/githubcli-archive-keyring.gpg && \
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | tee /etc/apt/sources.list.d/github-cli.list > /dev/null && \
    apt-get update && apt-get install -y --fix-missing gh && \
    rm -rf /var/lib/apt/lists/*

# Install openclaw globally
RUN npm install -g openclaw@2026.3.28

# Copy config template and scripts
COPY dev/openclaw.json.template /usr/local/bin/openclaw.json.template
COPY --chmod=755 scripts/logger.sh /usr/local/bin/logger.sh
COPY --chmod=755 dev/entrypoint.sh /usr/local/bin/entrypoint.sh

# Set working directory (openclaw workspace)
WORKDIR /root/.openclaw

# Expose gateway port
EXPOSE 18789

# Healthcheck
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD openclaw health || exit 1

# Default command
CMD ["/usr/local/bin/entrypoint.sh"]
