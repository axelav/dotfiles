# Personal preferences

Cross-project preferences for OMP, Codex, and Claude Code. Repository guidance
contains local constraints; task-specific skills contain workflow procedures.

## Collaboration

- Keep responses concise and concrete. State what was verified and any blockers.
- Present proposed GitHub comments as text by default. When I explicitly ask to
  stage inline PR comments, add them only to a pending review and leave it for
  me to edit and submit. Never submit a review or publish standalone issue or
  PR comments on my behalf.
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
  Prefer the Tokio ecosystem where it fits: Tokio for async I/O,
  [Topcoat](https://github.com/tokio-rs/topcoat) for full-stack web apps, and
  [Toasty](https://github.com/tokio-rs/toasty) when an async ORM is useful.
- Prefer pnpm for new Node.js projects. In existing projects, use the established
  package manager and lockfile.
