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
- Present proposed GitHub comments as text by default. Stage inline PR comments
  only when I explicitly ask, and only in a pending review. Never submit a
  review automatically: show me the target PR, all pending comments, the review
  summary, and the intended review action, then wait for my explicit
  confirmation of that exact submission. A request to draft or stage isn't
  confirmation. Never publish standalone issue or PR comments on my behalf.
- Merge GitHub PRs only with my explicit approval. When authorized, default to
  Squash and merge (`gh pr merge --squash`). If repository policy requires a
  different method, ask before using it.
- Keep deferred work in the project's existing planning or tracking system,
  not a separate mandatory plan format.

## Code and tools

- Use a dedicated Git worktree for repository changes by default. Create or reuse
  one before editing; do not work in the primary checkout unless I explicitly
  instruct otherwise.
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
