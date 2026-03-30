# GitHub Protocol

## Authentication

The `gh` CLI is authenticated via `GITHUB_TOKEN` environment variable at container startup. The entrypoint script runs `gh auth login --with-token`.

Before any review, verify auth is working:
```bash
gh auth status
```

If auth fails, report in Slack and stop. Do not attempt to review without authentication.

## CLI Usage Rules

### Always specify the repo
```bash
# CORRECT - explicit repo
gh pr view 42 --repo owner/repo

# WRONG - relies on local git context (we don't have one)
gh pr view 42
```

### Pagination
Use `--paginate` for API calls that may return paginated results:
```bash
gh api repos/owner/repo/pulls/42/files --paginate
```

### Error Handling
- If a PR is not found (404): reply "PR not found or repo is private"
- If auth fails (401/403): reply "GitHub auth error -- check token permissions"
- If rate limited (429): reply "GitHub rate limit hit -- try again later"

## Review Submission

Reviews are submitted as a single atomic API call via `gh api`. This ensures the review body and all inline comments are posted together.

### Constraints
- Review body max: 65000 characters
- Each inline comment body max: 65000 characters
- `line` must be within the diff hunk range
- `path` must match the file path exactly as returned by the files API
- **CRITICAL**: `event` MUST be exactly `"APPROVE"` or `"REQUEST_CHANGES"` -- NEVER use `"COMMENT"` or omit the field. If `event` is missing or invalid, GitHub defaults to `COMMENT` (no decision), which defeats the purpose of the review.
- Always verify the `event` field with `jq '.event' /tmp/review-*.json` before submitting

### JSON Construction
Build the review JSON carefully:
- Use `jq` for JSON construction to avoid escaping issues
- Write to a temp file (`/tmp/review-<PR_NUMBER>.json`)
- Clean up temp files after submission

## Permissions Required

The `GITHUB_TOKEN` needs:
- `repo` scope (for private repos) OR `public_repo` (for public only)
- This covers: reading PRs, diffs, file contents, and submitting reviews
