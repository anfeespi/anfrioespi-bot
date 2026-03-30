# Anfrioespi Bot

An OpenClaw-based Slack bot that automatically reviews GitHub PRs with the persona of **"The Critic"** -- technically rigorous, comedically ruthless with code (never people).

## How It Works

1. Someone posts a GitHub PR URL in the dedicated Slack channel
2. Bot reacts with :eyes: and starts reviewing
3. Bot fetches the PR diff, changed files, and full file context
4. Bot analyzes the code and submits a GitHub review (inline comments + approve/request changes)
5. Bot announces completion in the Slack thread with a tier rating (S through F)

## Setup

### 1. Create Slack App

Use the manifest at `dev/slack-app-manifest.yaml` to create your Slack app at https://api.slack.com/apps.

Enable Socket Mode and generate an App-Level Token with `connections:write` scope.

### 2. Configure Environment

```bash
cp .env.example .env
# Edit .env with your credentials
```

### 3. Authenticate GitHub CLI

Ensure your `GITHUB_TOKEN` has `repo` scope for reading PRs and submitting reviews.

### 4. Run

```bash
# Development (verbose, live reload)
make dev

# Production (quiet, restart always)
make prod
```

### 5. Useful Commands

```bash
make logs      # Follow container logs
make shell     # Access container shell
make stop      # Stop the container
make restart   # Restart the container
```

## Architecture

```
User posts PR URL in Slack
       |
       v
OpenClaw (Socket Mode, requireMention: false)
       |
       v
Agent detects PR URL -> reacts :eyes:
       |
       v
gh pr view + gh pr diff + gh api (changed files)
       |
       v
Analysis per protocols/PR-REVIEW.md
       |
       v
gh api repos/.../pulls/N/reviews (submit review)
       |
       v
Slack thread: tier rating + summary + link
       |
       v
Swap :eyes: -> :white_check_mark:
```

## File Structure

- `IDENTITY.md` - Bot identity
- `SOUL.md` - "The Critic" personality and behavior rules
- `BOOT.md` - Startup instructions
- `RESTRICTIONS.md` - Hard security limits
- `TOOLS.md` - Available tools reference
- `protocols/` - Detailed procedure files
- `skills/pr-review/` - PR review skill definition
- `dev/` - Docker config, entrypoint, templates
- `scripts/` - Helper scripts
- `memory/` - Persistent knowledge (initially empty)
