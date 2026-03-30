#!/bin/bash
set -e

# Source structured logger (fallback to echo if not available)
if [ -f /usr/local/bin/logger.sh ]; then
    source /usr/local/bin/logger.sh
else
    log_info()  { echo "[INFO]  $1: $2"; }
    log_warn()  { echo "[WARN]  $1: $2"; }
    log_error() { echo "[ERROR] $1: $2"; }
fi

log_info "boot.started" "Anfrioespi Bot starting"

# Create required directories
mkdir -p /root/.openclaw/agents/main/sessions
mkdir -p /root/.openclaw/credentials
mkdir -p /root/.openclaw/devices
mkdir -p /root/.openclaw/extensions
mkdir -p /root/.openclaw/memory
mkdir -p /root/.openclaw/media
chmod 700 /root/.openclaw

# Determine which env file to use
if [ -n "$ENV_FILE" ]; then
    : # Use explicitly set ENV_FILE
elif [ -f "/root/.openclaw/.env.prod" ]; then
    ENV_FILE=".env.prod"
elif [ -f "/root/.openclaw/.env" ]; then
    ENV_FILE=".env"
fi

# Source env file if exists
if [ -n "$ENV_FILE" ] && [ -f "/root/.openclaw/$ENV_FILE" ]; then
    echo "Loading environment from $ENV_FILE..."
    set -a
    source /root/.openclaw/$ENV_FILE
    set +a
    env_count=$(grep -cv '^#\|^$' /root/.openclaw/$ENV_FILE 2>/dev/null) || env_count=0
    log_info "boot.env_loaded" "Environment loaded from $ENV_FILE" "{\"var_count\":$env_count}"
fi

# Set defaults for optional env vars
export VERBOSE_DEFAULT="${VERBOSE_DEFAULT:-off}"
export SUPPRESS_TOOL_ERRORS="${SUPPRESS_TOOL_ERRORS:-false}"

# Generate openclaw.json from template
echo "Generating openclaw.json from template..."
export OPENCLAW_GATEWAY_TOKEN="${OPENCLAW_GATEWAY_TOKEN:-dev-token-local}"
chmod 644 /root/.openclaw/openclaw.json 2>/dev/null || true
envsubst '$SLACK_BOT_TOKEN $SLACK_APP_TOKEN $OPENCLAW_GATEWAY_TOKEN $VERBOSE_DEFAULT $SUPPRESS_TOOL_ERRORS' < /usr/local/bin/openclaw.json.template > /root/.openclaw/openclaw.json

log_info "boot.config_generated" "Configuration generated from template"

# Authenticate gh CLI with token
if [ -n "$GITHUB_TOKEN" ] && [ "$GITHUB_TOKEN" != "ghp_..." ]; then
    echo "$GITHUB_TOKEN" | gh auth login --with-token 2>/dev/null || true
    gh auth status 2>&1 || log_warn "boot.gh_auth" "GitHub CLI auth check failed"
    log_info "boot.gh_authenticated" "GitHub CLI authenticated"
else
    log_warn "boot.gh_missing" "GITHUB_TOKEN not set or placeholder"
fi

# Run doctor to validate config
doctor_exit=0
openclaw doctor --fix || doctor_exit=$?
log_info "boot.doctor_completed" "Doctor check completed" "{\"exit_code\":$doctor_exit}"

# Re-generate openclaw.json after doctor (doctor may overwrite)
chmod 644 /root/.openclaw/openclaw.json 2>/dev/null || true
envsubst '$SLACK_BOT_TOKEN $SLACK_APP_TOKEN $OPENCLAW_GATEWAY_TOKEN $VERBOSE_DEFAULT $SUPPRESS_TOOL_ERRORS' < /usr/local/bin/openclaw.json.template > /root/.openclaw/openclaw.json

# Set workspace permissions
find /root/.openclaw -type d -exec chmod 755 {} \; 2>/dev/null || true
find /root/.openclaw -type f -exec chmod 644 {} \; 2>/dev/null || true

# Start Chrome headless with remote debugging
log_info "boot.chrome_starting" "Starting Chrome headless on port 9222"
mkdir -p /root/.config/google-chrome
chromium --headless --no-sandbox --disable-gpu \
  --remote-debugging-port=9222 \
  --remote-debugging-address=0.0.0.0 \
  --user-data-dir=/root/.config/google-chrome \
  --no-first-run \
  about:blank &
CHROME_PID=$!
sleep 1
if kill -0 $CHROME_PID 2>/dev/null; then
    log_info "boot.chrome_started" "Chrome headless running" "{\"pid\":$CHROME_PID}"
else
    log_warn "boot.chrome_failed" "Chrome headless failed to start"
fi

log_info "boot.gateway_starting" "Starting gateway"
exec openclaw gateway run
