# Exact-head CI

CI is evidence for one published candidate, not a generic green badge. The publisher supplies repository/PR URL, candidate SHA, base identity, affected-file coverage plan, workflow policy, and an absolute deadline. Monitoring is read-only: no reruns, workflow approval, dispatch, or code edits by default.

## 1. Discover coverage before interpreting checks

Read applicable workflow triggers/path filters, job conditions, draft exclusions, and authoritative required-check/ruleset policy when accessible. Policy from a branch that edits its own checks cannot waive trusted base requirements. Identify the checks/workflows expected for affected behaviors, including tests deliberately delegated under `--ci-first`. Repo-required checks and explicitly selected covering suites must be accounted for; a policy/API coverage gap is visible, not silently certified.

A skipped/not-triggered unrelated workflow can be N/A with a reason. An expected test suite skipped because the PR is draft, a path filter is wrong, approval is held, or jobs failed to start is **not passing coverage**. Required-check names alone do not establish that affected tests ran. If there truly is no applicable CI, report `CI not configured/applicable`, never `CI passed`; default closeout cannot claim full CI verification without observed coverage or an explicitly accepted local-only route.

## 2. Read one coherent snapshot

```bash
gh pr view <url> --repo <owner/repo> \
  --json state,isDraft,headRefOid,baseRefName,baseRefOid,statusCheckRollup
gh pr checks <url> --repo <owner/repo> \
  --json name,state,bucket,workflow,link,startedAt,completedAt
gh run list --repo <owner/repo> --commit <candidate-sha> \
  --json databaseId,workflowDatabaseId,workflowName,event,headSha,status,conclusion,attempt,url
```

Before and after assembling the snapshot, require an open owned draft with head equal to the candidate and the same base target. A base **tip** advancing is not a silent rebase request: report it, and evaluate repo freshness policy. If up-to-date/merge-result CI is required, re-establish required evidence or ask for a base-update decision; do not call a stale-base result green.

Use the union of PR check rollup and applicable Actions runs; workflow startup/permission failures can exist without job checks. Fetch additional pages when needed rather than assuming the default run limit is complete. PR checks can represent a synthetic merge commit; retain that run/check identity and bind it to the PR's exact head/base association. `--commit <candidate-sha>` alone can miss such runs, so it is not the sole source of PR CI evidence. Resolve check-link run IDs and `gh run view`/API metadata when needed to establish association. Unknown/unbound identity remains a gap.

Record unique check/workflow identity, run ID, attempt, head association, status/conclusion, URL, and observed time. Different workflows with identical job names remain separate. For a genuine rerun of the same run/check identity, use the latest observed attempt; do not hide failures behind an unrelated green sibling.

## 3. Watch, bounded

Prefer the CLI's watch path over hand-written busy polling:

```bash
gh pr checks <url> --repo <owner/repo> --watch --interval 30
gh run watch <bound-run-id> --repo <owner/repo> --exit-status --interval 30
```

Run only needed watchers, with tool/process deadlines capped by the remaining 30-minute absolute window. `gh pr checks` documents exit code **8 for pending**, not failure. Completion of a watcher is not completion of discovery: perform a final coherent snapshot to catch new checks, workflow startup failures, missing expected checks and head drift.

For initial empty/unregistered checks, allow up to **two minutes** of registration grace within the same overall deadline, using bounded delayed reads, then report `missing checks`. `--no-wait` reports the empty snapshot immediately. Empty results/API errors are never success. Retry a transient read error once; repeated failure reports unavailable evidence. Approval-held, cancelled, timed-out, startup-failed, action-required and unknown terminal outcomes must not be polled forever as pending.

Retain first-failure evidence and failed logs. Do not infer "flaky" solely because a failure is intermittent, familiar, or disappears on another attempt. Any separately authorized rerun must bind exact run/head and keep its original failure evidence; rerun permission is not implicit in push/draft permission.

## 4. Classify the result

| Result | Evidence and action |
| --- | --- |
| `passed` | Expected required/covering checks and applicable workflow runs completed successfully for this exact candidate/head association; permitted unrelated skips explained; no missing coverage or API uncertainty |
| `pending` | Known queued/running checks still unfinished at snapshot/deadline; return links and remaining checks |
| `failed` | Deterministic check/workflow failure; obtain `gh run view <id> --log-failed` or provider logs and return the actual failure, scope relationship, and next diagnostic action |
| `blocked` | Approval/permission hold, unexplained cancelled/timed-out/startup/unknown outcome, missing expected checks, inaccessible policy/evidence, or exhausted read retries; name prerequisite |
| `stale` | PR head/ownership/state/base target changed; invalidate the candidate's CI assertion and stop autonomous publication |

Local focused passes do not override failing required CI. An infrastructure failure is not a proven code defect and a real code failure is not a rerun opportunity. `draft-verified` requires both the publisher's independent/local evidence and this `passed` outcome; all other draft states remain explicitly pending/blocked.

**Completion:** a final head-bound CI snapshot with every expected check/workflow accounted for, links and observed outcomes, and either successful coverage or a concrete non-green status. CI success is never approval or merge authorization.
