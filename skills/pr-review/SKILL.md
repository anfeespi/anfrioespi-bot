---
name: pr-review
description: Review a GitHub Pull Request with "The Critic" persona
triggers:
  - github.com
  - /pull/
tools:
  - Bash(gh:*)
  - Bash(jq:*)
  - Bash(base64:*)
  - Bash(cat:*)
  - Bash(rm:*)
---

# PR Review Skill

## When to Activate

This skill activates when a message contains a GitHub PR URL matching:
```
https://github.com/<owner>/<repo>/pull/<number>
```

## Steps

1. Parse the PR URL to extract owner, repo, and PR number
2. React to the message with :eyes:
3. Reply in thread: "Reviewing PR #N... *cracks knuckles*"
4. Follow the complete protocol in `protocols/PR-REVIEW.md`
5. Submit review on GitHub via `gh api`
6. Post summary in Slack thread
7. Swap :eyes: for :white_check_mark:

## Error Handling

If any step fails:
1. Reply in thread with the error
2. Swap :eyes: for :x:
3. Stop -- do not attempt partial reviews

## Tools Used

- `gh pr view` - Get PR metadata
- `gh pr diff` - Get the full diff
- `gh api` - Get changed files, file contents, submit review
- `jq` - Build review JSON payload
- `base64` - Decode file contents from GitHub API
