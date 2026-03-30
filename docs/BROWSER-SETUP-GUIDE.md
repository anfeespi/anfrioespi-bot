# Browser Setup Guide for OpenClaw Bots

Step-by-step guide to add Chrome headless browser support to an OpenClaw-based bot running in Docker.

---

## What You're Building

An OpenClaw agent that can navigate websites, click elements, fill forms, take screenshots, and send them via Slack — all from inside a Docker container.

## Architecture

```
┌─────────────────────────────────────────┐
│  Docker Container                       │
│                                         │
│  ┌──────────────┐  ┌────────────────┐   │
│  │  Chromium     │  │  OpenClaw      │   │
│  │  (headless)   │◄─│  Gateway       │   │
│  │  port 9222    │  │  port 18789    │   │
│  └──────────────┘  │                │   │
│                     │  Browser Server│   │
│                     │  port 18791    │   │
│                     └────────────────┘   │
└─────────────────────────────────────────┘
```

OpenClaw's browser server (18791) connects to Chrome headless (9222) via CDP (Chrome DevTools Protocol) using an `existing-session` profile.

---

## Step 1: Install Chromium in Dockerfile

Add `chromium` to the apt-get install line in your `Dockerfile`:

```dockerfile
RUN apt-get update && apt-get install -y --fix-missing git curl gettext-base jq \
    chromium \
    && ...rest of your install...
```

**Why Chromium and not Chrome?** Chromium is available in Debian/Ubuntu repos and works identically for headless automation. No need for Google's apt repo.

---

## Step 2: Start Chrome Headless in Entrypoint

Add this to your `entrypoint.sh` BEFORE `exec openclaw gateway run`:

```bash
# Start Chrome headless with remote debugging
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
    echo "Chrome headless running (PID $CHROME_PID)"
else
    echo "WARNING: Chrome headless failed to start"
fi
```

### Critical flags explained

| Flag | Why |
|------|-----|
| `--headless` | No GUI needed in container |
| `--no-sandbox` | Required in Docker (no user namespaces) |
| `--disable-gpu` | No GPU in container |
| `--user-data-dir=/root/.config/google-chrome` | **CRITICAL** — OpenClaw looks for `DevToolsActivePort` at this exact path. Without this, you get: `Could not find DevToolsActivePort for chrome at /root/.config/google-chrome/DevToolsActivePort` |
| `--remote-debugging-port=9222` | CDP endpoint for OpenClaw to connect to |
| `--no-first-run` | Skip Chrome setup wizard |
| `about:blank` | Open at least one tab — OpenClaw needs tabs to be available |

---

## Step 3: Expose Port in docker-compose.yml

```yaml
ports:
  - "${OPENCLAW_PORT:-18789}:18789"
  - "9222:9222"  # Chrome DevTools (optional, for external debugging)
```

Port 9222 exposure is optional — it's only needed if you want to debug Chrome from outside the container.

---

## Step 4: Configure openclaw.json

Three sections need to be added/modified:

### 4a. Browser section (top-level)

```json
{
  "browser": {
    "enabled": true,
    "defaultProfile": "docker-chrome",
    "profiles": {
      "docker-chrome": {
        "driver": "existing-session",
        "color": "#4A90D9"
      }
    }
  }
}
```

**Important notes:**
- `driver` must be `"existing-session"` — NOT `"cdp"` (invalid), NOT `"openclaw"` (tries to launch its own Chrome, fails in containers)
- `color` is REQUIRED — OpenClaw validates it
- Valid drivers are: `"openclaw"`, `"clawd"`, `"existing-session"`
- The `"existing-session"` driver finds Chrome via the `DevToolsActivePort` file at `/root/.config/google-chrome/DevToolsActivePort`

### 4b. Tools section (top-level)

```json
{
  "tools": {
    "allow": ["browser"]
  }
}
```

This gives the agent permission to use browser tools. Without it, the agent won't have access even if the browser server is running.

**Important:** `tools` is a TOP-LEVEL key. Do NOT put it under `agents.defaults` — that will fail with `Unrecognized key: "tools"`.

### 4c. Plugins section

```json
{
  "plugins": {
    "allow": ["browser", "slack"],
    "entries": {
      "slack": { "enabled": true }
    }
  }
}
```

**WARNING:** The `allow` array is a WHITELIST. If you add `"browser"` but forget `"slack"`, Slack will stop connecting. Always include ALL plugins you need.

---

## Step 5: Tell the Agent About Browser Tools

Update your `TOOLS.md` (or equivalent agent instructions) so the agent knows what tools it has:

```markdown
## Browser (OpenClaw Native)
You have FULL browser interaction capabilities via OpenClaw's built-in browser tools. You CAN:
- **Navigate**: `browser_navigate` — go to any URL
- **Snapshot**: `browser_snapshot` — get page accessibility tree with element references (refs)
- **Screenshot**: `browser_take_screenshot` — capture visual screenshot
- **Click**: `browser_click` — click any element by ref from snapshot
- **Type**: `browser_type` — type text into any element
- **Fill forms**: `browser_fill_form` — fill form fields
- **Wait**: `browser_wait_for` — wait for elements/conditions
- **Evaluate JS**: `browser_evaluate` — run JavaScript on the page

### Workflow
1. Use `browser_snapshot` to get the page tree with element `ref` IDs
2. Use `browser_click`/`browser_type` with those refs to interact
3. Use `browser_take_screenshot` to capture results

### File paths
- Save all screenshots to `/root/.openclaw/media/` — this is the ONLY allowed directory for sending files in Slack
- Example filename: `/root/.openclaw/media/screenshot.png`
```

**Why this matters:** Without explicit instructions, the agent may think it can only take static screenshots and can't interact with pages. It needs to know about `browser_snapshot` refs for clicking/typing.

---

## Step 6: Screenshot File Path

Screenshots MUST be saved to the workspace's `media/` directory for Slack to be able to send them. Any other path will fail with:

```
Local media path is not under an allowed directory: /tmp/screenshot.png
```

The allowed directory is: `/root/.openclaw/media/`

Make sure the directory exists in your entrypoint:

```bash
mkdir -p /root/.openclaw/media
```

---

## Common Errors and Solutions

### `plugin not found: browser`
**Cause:** OpenClaw version too old.
**Fix:** Update to `openclaw@2026.3.28` or later. The browser plugin was added after `2026.3.2`.

### `Unrecognized key: "tools"` under agents.defaults
**Cause:** `tools` config placed under `agents.defaults`.
**Fix:** Move `tools` to the top level of `openclaw.json`.

### `browser.profiles.X.driver: Invalid input`
**Cause:** Using `"cdp"` as driver.
**Fix:** Use `"existing-session"`. Valid values: `"openclaw"`, `"clawd"`, `"existing-session"`.

### `browser.profiles.X.color: Invalid input: expected string, received undefined`
**Cause:** Missing `color` field in profile.
**Fix:** Add `"color": "#4A90D9"` (or any hex color).

### `Could not find DevToolsActivePort`
**Cause:** Chromium's `--user-data-dir` doesn't match where OpenClaw looks.
**Fix:** Set `--user-data-dir=/root/.config/google-chrome`.

### `timed out waiting for tabs to become available`
**Cause:** Chrome has no open tabs.
**Fix:** Add `about:blank` as an argument when launching Chromium.

### `Local media path is not under an allowed directory`
**Cause:** Screenshot saved to `/tmp/` or other non-workspace path.
**Fix:** Save to `/root/.openclaw/media/`.

### `Slack not connecting after adding browser plugin`
**Cause:** `plugins.allow` is a whitelist — only listed plugins load.
**Fix:** Add both `"browser"` and `"slack"` to `plugins.allow`.

### dbus/Vulkan/GCM errors in logs
**Cause:** No D-Bus, GPU, or Google services in container.
**Fix:** Ignore — these are harmless. Chrome works fine without them.

---

## Full openclaw.json Example

```json
{
  "agents": {
    "defaults": {
      "workspace": "/root/.openclaw",
      "model": {
        "primary": "anthropic/claude-opus-4-6"
      }
    }
  },
  "tools": {
    "allow": ["browser"]
  },
  "browser": {
    "enabled": true,
    "defaultProfile": "docker-chrome",
    "profiles": {
      "docker-chrome": {
        "driver": "existing-session",
        "color": "#4A90D9"
      }
    }
  },
  "plugins": {
    "allow": ["browser", "slack"],
    "entries": {
      "slack": { "enabled": true }
    }
  },
  "channels": {
    "slack": {
      "mode": "socket",
      "enabled": true,
      "botToken": "${SLACK_BOT_TOKEN}",
      "appToken": "${SLACK_APP_TOKEN}"
    }
  },
  "gateway": {
    "mode": "local",
    "bind": "lan",
    "auth": {
      "token": "${OPENCLAW_GATEWAY_TOKEN}"
    }
  }
}
```

---

## Verification Checklist

After `make restart`, confirm in the logs:

1. `Chrome headless running` — Chromium started
2. `DevTools listening on ws://127.0.0.1:9222/...` — CDP endpoint ready
3. `[browser/service] Browser control service ready (profiles=N)` — OpenClaw detected the profile
4. `[slack] socket mode connected` — Slack still works
5. No `Config invalid` errors

Then test by asking the agent to navigate to a URL and take a screenshot.
