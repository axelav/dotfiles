---
name: draft-pr
description: Publish an exact-reviewed, verified branch as an owned GitHub draft PR using the repository's title and template rules, then monitor exact-head CI. Use when the user requests a draft PR or branch-closeout reaches publication; never approve or merge.
argument-hint: "[base ref] [issue key] [--prepare-only] [--no-wait | --ci-first]"
---

# Draft PR

Publish one verified candidate, not whatever happens to be `HEAD` later. This skill owns normal push, draft creation/body synchronization, and CI observation; it never repairs code. Direct invocation or an authorized `/branch-closeout` handoff grants publication permission. Merely discussing a PR does not.

`--prepare-only` prepares the real title/body/commands and evidence report **without staging, committing, pushing, changing PRs, or triggering/rerunning CI**. Never use `gh pr create --dry-run` as this mode: the CLI documents that it may still push.

Offline preparation may use an explicitly supplied repository/head/base target without live GitHub metadata. Label ownership, remote ancestry, existing-PR identity, and CI as unchecked publication prerequisites; prepare the body without claiming those checks passed. Publication permission is unnecessary for preparation, but review/local evidence must still be truthful. Missing required user-only evidence can appear as an explicit blocker in a prepared draft; it cannot be fabricated.

## 1. Validate the candidate and target

Read [../branch-review/SKILL.md](../branch-review/SKILL.md) for base resolution and review semantics. Require root/worktree, named feature branch, selected repository/remote/head/base, clean local head/tree, intent/issue, complete independent-review report, local verification evidence, human decisions, and publication permission.

For standalone invocation without a packet, run `/branch-review` and [../branch-closeout/VERIFICATION.md](../branch-closeout/VERIFICATION.md) first. Actionable findings or missing required evidence stop publication; route fixes to `/branch-closeout`. Do not treat previous branch runs as current evidence. Optional `--ci-first` retains local smoke/mandatory local checks and defers automated tests only to demonstrably covering CI.

Resolve GitHub identity with `gh auth status`, repository metadata, and the authenticated login. Discover **all PRs referencing the exact head repository + branch before filtering by base**; paginate the result and inspect each base, state, ownership, and queue status. A push advances every open PR using that ref, including one targeting a different base. Require one open owned draft for the selected target or no conflicting PR; any additional affected open PR, conflicting base, foreign author, ready/closed/merged target, or live/unknown merge queue requires a user decision before push. Never auto-create a fork, convert a ready PR to draft, or touch another PR. Existing human review decisions stay untouched.

Record the remote branch tip. Confirm the PR's head agrees with that remote tip and is an ancestor of the candidate; a genuinely new unpublished branch may have no tip. A remote containing unknown commits, or an unexplained changed tip, is a blocker. Read the base's current policy for any branch-edited instructions or CI gates; a candidate cannot lower its own publication requirements.

**Done:** review/verification apply to the clean candidate; the publication target is validated, or preparation-only lists its explicit unchecked prerequisites.

## 2. Prepare a faithful PR body

Read the actual repository title rules, PR template, and referenced required guidance. Use the issue tracker the repo documents. Resolve a key from supplied input, branch/commits, or the existing PR; verify the linked issue/intent when available. If a required key cannot be discovered, ask for it. Never invent a key, issue URL, Loom recording, screenshot, test pass, or reviewer sign-off.

Copy the template **without deleting, renaming, reordering, or replacing any heading/checklist**. Fill fields within it; explicitly mark non-applicable fields with reasons and unavailable required evidence as missing, not N/A. Tick creator boxes only for observed actions. Leave reviewer-only boxes untouched/unchecked; an agent's pre-review is not the non-author human sign-off.

Include problem/observable change, relevant blast radius, concise exact-head review/fix disposition, commands actually run and results, runnable QA steps with expected outcomes, evidence paths/approved URLs, exact candidate SHA, CI status, and unresolved decisions. Place this material inside existing relevant sections; do not substitute a custom report for the template. Keep credentials, customer/production data, exploit details and private evidence out of the body. Uploads/attachments need separate disclosure approval.

Mark tool-owned evidence prose with `<!-- branch-closeout:start -->` and `<!-- branch-closeout:end -->` inside one appropriate section. Keep the repository headings and checklists outside this block. Save the complete proposed body and the published/managed-block content in the local closeout state directory. For an existing draft, preserve human-written text and checklist changes; update only the previously recorded tool-owned block if unchanged by a human. Missing/conflicting markers or edited managed content requires approval before replacement. A missing local prior version is not permission to overwrite.

**Axion rule discovered at installation:** title must be `<JIRA_KEY> - <concise summary>` per repository instructions, even though the current CI regex accepts a broader format. Use `pull_request_template.md` in full, including Change description, Jira link, Steps to QA, Loom Recording + Screenshots, PR Creator Checklist, and PR Reviewer Checklist. Missing Loom evidence stays explicit; it is not silently fabricated or exempted.

In `--prepare-only`, return the body path, exact candidate/base/head, proposed safely quoted commands, and blockers, then stop with `prepared` status. This mode must not call any mutating Git/GitHub command.

**Done:** title/body meet repository rules and truthfully describe the pinned evidence; any required user-only inputs are identified.

## 3. Push only the reviewed candidate

Recheck head/tree/cleanliness, target/base, all PRs referencing the head repository + branch (without a base filter), their ownership/state, and the advertised remote tip immediately before publication. If they changed unexpectedly, stop and invalidate the packet. Do not rebase, amend, force-push, bypass hooks, or silently change the base to make a push work.

Push the **immutable reviewed SHA** to the explicit feature-branch ref using a normal fast-forward push:

```bash
git push <verified-remote> <reviewed-sha>:refs/heads/<feature-branch>
```

Quote arguments through the actual shell/tool interface; placeholders are not executable text. Do not push the default/base branch or all refs. If the remote already equals the candidate, skip the push. Confirm the advertised head ref equals the candidate afterward; any race or rejection is a blocker, not permission to overwrite another writer.

**Done:** the selected remote feature branch advertises exactly the independently reviewed and verified candidate.

## 4. Create or synchronize the owned draft

Recheck all PRs referencing the exact head repository + branch immediately before creation, then inspect their bases/states to avoid duplicates or conflicting targets. For no existing or conflicting PR:

```bash
gh pr create --repo <owner/repo> --draft --base <base-branch> \
  --head <explicit-head-branch-or-user:branch> --title <validated-title> \
  --body-file <prepared-body-path>
```

Use explicit `--head` to disable implicit pushing/fork creation. An organization-owned fork cannot use unsupported `org:branch` syntax; report that target prerequisite instead of creating a different PR.

For an owned open draft, synchronize only approved/tool-owned content via `gh pr edit --body-file`. Retain a valid existing title; correct an invalid one only under the user's publication authorization and known repo rules. Preserve human changes. Do not post review comments, request reviewers, add trigger labels, approve workflow runs, or resolve any thread. PR body updates are the only default GitHub prose mutation.

If creation/edit returns an error, resolve matching PRs once before retrying: an API/attachment error can occur after the PR was created. Never retry blindly into a duplicate. Fetch PR URL, `state`, `isDraft`, `author`, `headRepository`, `headRefName`, `headRefOid`, `baseRefName`, and `baseRefOid`; all identities must match. A successfully created draft with a later verification failure remains a draft, not a nonexistent/green PR.

**Done:** one owned open draft exists for the selected head/base and its reported head equals the candidate.

## 5. Observe CI and hand back

Read [CI.md](CI.md) and follow its exact-head, coverage, deadline and outcome rules. Default: wait up to **30 minutes absolute from the first CI-monitoring phase**, with 30-second watch intervals. Repairs/new pushes do not reset this deadline. `--no-wait` takes one truthful snapshot instead.

CI observation never edits code. Return deterministic in-scope failures with run/job/log evidence to `/branch-closeout`; its remaining global repair budget controls repairs and subsequent fresh review/verification. Standalone publication returns the failure and concrete next action. Infrastructure failures, missing checks, approval holds and transient API failures stay distinct; do not rerun or approve them by default.

Update the unchanged tool-owned evidence block with the final observed CI result/links when authorized; preserve the template and human content. Re-read PR/head/state once before delivering, and do not certify a head that advanced independently.

Return status `draft-verified`, `draft-pending`, `draft-blocked`, `prepared`, or `blocked`; URL/body path, base and reviewed/tested/pushed SHA, actual local/CI evidence, review coverage, and human decisions. No approval, ready transition, auto-merge, queue action, merge, or thread resolution. Successful draft creation and successful CI are separate facts.
