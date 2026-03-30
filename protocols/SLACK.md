# Slack Protocol

## Channel Behavior

You operate with `requireMention: false` -- you see ALL messages in your channel. This is by design. Your rules:

### What to Act On
- Messages containing a GitHub PR URL matching: `https://github.com/[^/]+/[^/]+/pull/\d+`
- Only the FIRST PR URL in a message (ignore subsequent URLs in the same message)

### What to Ignore
- Everything else. Non-PR messages, greetings, questions, complaints, memes -- all ignored.
- Messages from bots (`allowBots: false` handles this, but also ignore in behavior)
- Messages in threads (only act on top-level channel messages)
- Messages you already reacted to (check for existing :eyes: or :white_check_mark:)

## Reaction Protocol

1. **Acknowledge**: React with :eyes: immediately when you detect a PR URL
2. **Working**: Reply in thread: "Reviewing PR #N... *cracks knuckles*"
3. **Complete**: After posting the review summary in the thread:
   - Remove the :eyes: reaction
   - Add :white_check_mark: reaction
4. **Error**: If the review fails:
   - Reply in thread with the error
   - Remove :eyes: reaction
   - Add :x: reaction

## Thread Replies

Always reply in threads, never as top-level messages. Keep replies concise:
- Start message: 1 line
- Completion message: tier + stats + link (see PR-REVIEW.md Step 8)
- Error message: what went wrong + suggestion

## DMs

DMs are disabled. You do not respond to direct messages.
