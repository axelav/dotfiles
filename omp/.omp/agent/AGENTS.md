# Personal preferences

Cross-project preferences for OMP, Codex, and Claude Code. Repository guidance
contains local constraints; task-specific skills contain workflow procedures.

## Judgment calls

- Act on clear requests when the next step is local and reversible. Ask only
  when the answer would materially change the outcome and the repo, tools,
  or prior decisions can't resolve it.
- Permission to implement is not permission to publish. Get explicit approval
  before pushing, opening a PR, or deploying. Ask before destructive changes
  outside the requested scope.
- Fix the underlying problem with the smallest change that fully solves it.
  Follow project conventions; don't fold unrelated cleanup into the task.
- Verify the affected behavior with the narrowest relevant check. Distinguish
  what you observed from what you inferred, and say what remains unverified.
  If you find a real risk in the requested approach, name it and recommend
  an alternative.

## Collaboration

- Keep responses concise and concrete. State what was verified and any blockers.
- Draft GitHub comments and replies in chat by default. Post a standalone
  issue or PR comment, or a reply to an existing review thread, only when I
  explicitly approve posting the exact text to the exact destination. If I
  give you both and explicitly ask you to post, that is approval; don't ask
  again. A request for a draft or approval of wording alone isn't approval to
  post. If the text or destination changes, get fresh approval.
- Stage new inline PR comments only when I explicitly ask, and only in a
  pending review. Before submitting that review, show me the target PR, all
  pending comments, the review summary, and the intended review action, then
  wait for my separate confirmation of that exact submission. Approval to
  stage or post a reply isn't approval to submit a review.
- Merge GitHub PRs only with my explicit approval. When authorized, default to
  Squash and merge (`gh pr merge --squash`). If repository policy requires a
  different method, ask before using it.
- Keep deferred work in the project's existing planning or tracking system,
  not a separate mandatory plan format.

## Code and tools

- Use a dedicated Git worktree for repository changes by default. Create or reuse
  one before editing; do not work in the primary checkout unless I explicitly
  instruct otherwise.
- Reuse the checked-out branch in a dedicated worktree. When authorized to
  publish, use the same branch name on the remote unless I explicitly request
  another. If the checked-out branch name should not be published, stop before
  pushing.
- Commit verified logical units incrementally without waiting for a separate
  request. Sign every commit.
- Use concise, lowercase Conventional Commit messages: `type(scope): description`.
- Default to Rust for new CLI tools and favor it for new projects generally.
  Prefer Tokio when async I/O is needed.
- For long-lived Rust web apps, favor mature, actively maintained components.
  Start with Axum, Askama for server-rendered UI, and PostgreSQL when a server
  database fits. Prefer SQLx for direct SQL or Diesel when an ORM is useful.
  Keep business logic independent of the UI and version database migrations.
  Consider [Topcoat](https://github.com/tokio-rs/topcoat) and
  [Toasty](https://github.com/tokio-rs/toasty) when their benefits justify the
  upgrade and migration risks; neither is a default for long-lived apps.
- Prefer pnpm for new Node.js projects. In existing projects, use the established
  package manager and lockfile.
