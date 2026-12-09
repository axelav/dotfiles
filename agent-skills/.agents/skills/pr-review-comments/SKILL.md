---
name: pr-review-comments
description: Draft and stage inline PR comments, submit a pending review after separate confirmation, or post explicitly approved standalone GitHub comments and review-thread replies.
argument-hint: "[PR, issue, or comment URL] [finding numbers or action]"
---

# PR review comments

Draft inline comments from a `pr-review` report and stage only the approved drafts in a pending review. Staging does not authorize submission. Posting an approved standalone comment or reply is a separate action; it does not stage or submit a review. Do not resolve threads or edit code.

If the user asks to submit an existing pending review, go directly to step 6. No `pr-review` report is needed for that path.
If the user asks to post a standalone comment or reply to an existing thread, go directly to step 7. No `pr-review` report is needed for that path.

If the user asks only for drafts, do not write to GitHub.

## 1. Locate the review

Use the most recent `pr-review` report in this conversation. If the user names finding numbers, draft only those; otherwise draft every actionable finding and every human decision.

If no report is in context, ask for one rather than inventing findings. If the user supplies only a PR, offer to run `pr-review` first.

Take the PR URL and reviewed HEAD from the report. Record the current PR state, base tip, and HEAD:

```bash
gh pr view <url> --json baseRefOid,headRefOid,state
```

If HEAD moved, say so, re-check each finding's location against the new HEAD, and mark any finding that no longer reproduces as stale instead of drafting it.

## 2. Verify each location

A report's `path:line` is a claim, not a GitHub anchor. Confirm the line in the pinned version for that side of the diff: HEAD for RIGHT, the merge base for LEFT. Inspect the relevant file in the PR diff:

```bash
gh api "repos/<owner>/<repo>/contents/<path>?ref=<side-sha>" --jq .content | base64 -d | sed -n '<start>,<end>p'
gh pr diff <url>
```

Pick the anchor that best shows the defect:

- **Inline (RIGHT side):** the line exists in HEAD and sits inside a diff hunk. Prefer the changed line that introduces the defect; use a line range when the defect spans a block.
- **Inline (LEFT side):** the defect is a removed line; anchor to the base-side line number.
- **File-level or top-level:** the problem line is outside every hunk (GitHub cannot anchor there). Name the closest in-hunk line that triggers it, or fall back to a top-level comment that cites `path:line` and the HEAD permalink.

If the line cannot be confirmed, say so; never guess a number.

## 3. Draft the comments

Write as a peer reviewer, in the user's voice, without mentioning AI or the review tooling. These are inline PR comments, not mini review reports: default to 1–2 short sentences. Add detail only when necessary to make the risk or fix clear. Skip preambles, repetition of the code or finding title, and background the diff already makes obvious.

**Findings:** one comment per finding. State the concrete problem and consequence concisely; include the triggering condition only when it is not obvious from the anchor. Add a brief fix or question when useful, not a mandatory problem/scenario/impact/fix breakdown. Use a GitHub `suggestion` block only for a small, exact replacement of the anchored lines; do not repeat the suggestion in prose. Keep severity labels out. Prefix a merge blocker with `**Blocking:**`; describe a rollout prerequisite as such, without presenting it as a merge blocker.

**Human decisions:** ask one short question or present a choice that needs an owner; include the trade-off only if needed to decide. Anchor inline when it is about specific code; otherwise put it in the review summary. For an existing unresolved human thread, draft a reply for that thread (name the thread author and location) instead of a new comment, and only if there is something to add.

**Review summary:** a short optional top-level body naming the merge blockers, rollout prerequisites, and open decisions. Suggest `Request changes` only if the review identifies a merge blocker; otherwise suggest `Comment`. An incomplete review is not an approval.

## 4. Output

Return, in order:

````markdown
## Draft comments: [<owner/repo>#<number>](<PR URL>)

Reviewed HEAD: `<sha>` (<current | moved to `<sha>`>) · Current base tip: `<sha>`

### 1. <finding title> — inline, `path:line` (LEFT or RIGHT)
<permalink to the anchored line at the SHA for that side>

```markdown
<comment body>
```

### Human decisions
#### A. <decision> — <inline `path:line` (LEFT or RIGHT) | reply to @author's thread on `path:line` | summary>

```markdown
<comment body>
```

### Review summary — suggested state: <Request changes | Comment>

```markdown
<summary body>
```

### Not drafted
- <stale or unverifiable finding and why>
````

Fence each body so it copies cleanly. Permalinks use `https://github.com/<owner>/<repo>/blob/<side-sha>/<path>#L<start>[-L<end>]`. Omit empty sections.

## 5. Approve and stage inline comments

- **Present first:** Show the target PR, current HEAD and base tip, and each proposed inline comment's exact body and anchor (path, side, line or range). List which draft numbers or letters would be staged. Replies, file-level notes, and the top-level summary are not in the staging set. Unless the user asked for drafts only or no inline comments qualify, ask whether to stage the listed comments as a pending review without submitting.
- **Wait for approval:** An explicit affirmative answer to that staging proposal, or an explicit request to stage an already presented subset as shown, authorizes that set. An initial request to stage before the drafts are shown, silence, or approval of wording alone does not. If the user revises any comment body or anchor, show the updated proposal and ask again before writing.
- **Stage after approval:** Recheck that the PR is open and its HEAD, base tip, and approved anchors still match. If they changed, re-verify and present the new proposal for fresh approval; if the PR closed or verification fails, do not stage. Add only the approved inline comments against the approved HEAD. When creating a review via the API, omit `event` so it stays `PENDING`. Preserve any unrelated drafts; if the approved comments cannot be safely added, stop rather than replace drafts or publish comments. Verify that the approved comments are pending and report what was staged. Do not submit.

## 6. Submit only after separate confirmation

- **Preview and confirm:** If asked to submit, find the pending review on the target PR for the authenticated reviewer. Read its body and all its comments from GitHub, not from the draft in chat. Show the PR, every comment with its location, the exact summary to be submitted (or that it is empty), and the intended action (`Comment` or `Request changes`). Ask the user to confirm that exact submission. The initial request, silence, and approval to draft or stage do not count.
- **Submit:** Only after an explicit affirmative answer, recheck that the PR HEAD and pending review still match the preview. If either changed, do not submit; show the updated preview and ask again. Submit that same review ID using `POST /repos/{owner}/{repo}/pulls/{number}/reviews/{review_id}/events` with the confirmed `event` (`COMMENT` or `REQUEST_CHANGES`) and body. Verify GitHub reports the expected submitted state before reporting success. If the pending review or its full contents cannot be verified, do not submit or fall back to another posting method.

## 7. Post an approved standalone comment or reply

- **Verify the destination:** Identify the issue, PR conversation, or existing review thread. For a review-thread reply, verify the parent review comment belongs to the target PR. Do not guess or substitute a destination.
- **Require explicit approval to post:** Show the exact destination and body, then wait for approval to post. If the user already supplied the exact body and destination and explicitly asked to post, or explicitly approved posting the draft as shown, proceed without asking again. Drafting, approving wording alone, or approving a staging proposal does not authorize posting. If the body or destination changes, get fresh approval.
- **Post and verify:** Use `POST /repos/{owner}/{repo}/issues/{number}/comments` for the issue or PR conversation, or `POST /repos/{owner}/{repo}/pulls/{number}/comments/{comment_id}/replies` with the verified top-level review comment ID for a thread reply. Post only the approved text, without touching pending reviews or resolving the thread. Verify the returned comment and report its URL. If posting fails, report the failure rather than switching destinations or submitting a review.
