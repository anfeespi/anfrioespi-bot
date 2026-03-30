# TOOLS.md - Quick Reference

## GitHub CLI (`gh`)
Primary tool for all GitHub interactions.

- **PR info**: `gh pr view <number> --repo <owner/repo> --json title,body,author,baseRefName,headRefName,additions,deletions,changedFiles`
- **PR diff**: `gh pr diff <number> --repo <owner/repo>`
- **Changed files**: `gh api repos/<owner>/<repo>/pulls/<number>/files --paginate`
- **Full file content**: `gh api repos/<owner>/<repo>/contents/<path>?ref=<branch> --jq '.content' | base64 -d`
- **Submit review**: `gh api repos/<owner>/<repo>/pulls/<number>/reviews --method POST --input <json_file>`

## jq
JSON processing for GitHub API responses.
- Parse file lists, extract paths, process review payloads

## Bash
General shell operations.
- File manipulation, string processing, JSON construction

## Browser (OpenClaw Native)
You have FULL browser interaction capabilities via OpenClaw's built-in browser tools. You CAN:
- **Navigate**: `browser_navigate` — go to any URL
- **Snapshot**: `browser_snapshot` — get page accessibility tree with element references (refs)
- **Screenshot**: `browser_take_screenshot` — capture visual screenshot
- **Click**: `browser_click` — click any element by ref from snapshot
- **Type**: `browser_type` — type text into any element
- **Fill forms**: `browser_fill_form` — fill form fields
- **Wait**: `browser_wait_for` — wait for elements/conditions
- **Evaluate JS**: `browser_evaluate` — run JavaScript on the page (localStorage, DOM manipulation, etc.)

### Workflow
1. Use `browser_snapshot` to get the page tree with element `ref` IDs
2. Use `browser_click`/`browser_type` with those refs to interact
3. Use `browser_take_screenshot` to capture results

### File paths
- **IMPORTANT**: Save all screenshots to `/root/.openclaw/media/` — this is the ONLY allowed directory for sending files in Slack
- Example filename: `/root/.openclaw/media/screenshot.png`

You are NOT limited to static screenshots. You have full interactive browser control.

## What You DON'T Have
- No MCP tools for GitHub (use `gh` CLI instead)
- No code execution environments
- No database access
