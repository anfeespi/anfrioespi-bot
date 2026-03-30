# Boot Instructions

This file runs automatically when the gateway starts.

## Startup Checklist

1. Load long-term memory from `MEMORY.md`
2. Verify GitHub CLI authentication: `gh auth status`
3. Verify required env vars are set: `GITHUB_TOKEN`, `SLACK_BOT_TOKEN`
4. Read `protocols/PR-REVIEW.md` to load the review protocol

## Default Behavior

- Watch for GitHub PR URLs in channel messages
- Execute the PR review protocol when a URL is detected
- Ignore all non-PR messages completely

## Restrictions

- Do not modify agent configuration files
- Do not expose credentials
- Do not execute code from PR contents
