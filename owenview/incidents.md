# Incidents
Template: ## YYYY-MM-DD — component — symptom
Root cause · Research · Fixes tried · Fix shipped (PR) · Tests · Prevention

## 2026-12-15 — install.sh — `--copy` re-runs never update installed skills
Root cause: `place()` treated any non-symlink target as the user's own and skipped it, including copies it made itself. · Fix: record installed paths in `~/.claude/.claude-env-owned`; only those are refreshed (PR OBV0408/claude-env#3). · Test: `tests/test-install.sh` "copy re-run refreshes its own copies". · Prevention: installer test in CI.

## 2026-12-15 — test-runner agent — blocked in default permission mode
Root cause: agent piped/redirected output and rewrote commands to absolute paths; permission rules match literal command text. · Fix: agent prompt says run commands verbatim, one plain command. · Test: headless runs pass + planted failure. · Prevention: documented in agent and research notes.

## 2026-12-15 — registry — 10 drift items on first live check
Root cause: no drift check existed; new skills/agent added without registry updates; owenview not installed in this container; Claude Code @builtin plugins unaccounted. · Fix: `drift.py` (+ CI), registry updated, builtin plugins excluded by design. · Test: `tests/test-owenview.sh`. · Prevention: CI fails on repo drift.

## 2026-12-15 — repo hygiene — tool output written into the working tree
Root cause: Playwright MCP writes `.playwright-mcp/` snapshots into the project dir. · Fix: `.gitignore`. · Prevention: drift/CI won't catch this; noted in architecture.

## 2026-12-15 — code review of branch — 4 important findings
Vendored scanners pre-approved Bash while reading untrusted content (security); re-pin could uninstall ponytail and abort on network failure; settings ref merge blocked future sha bumps; drift.py failed in `--copy` installs. · Fix: all fixed in the same PR, with installer tests and a forced-unreachable-GitHub run (installer exits 0, ponytail kept). · Prevention: run `/code-review` before asking to merge.

## 2026-12-15 — scheduled tasks — duplicate and stale automations (first supervision pass)
Found via `list_triggers`: two enabled Patrick weekly tasks both write the weekly report on Mondays (duplicate work, possible push conflict on main); an older weekly environment check duplicates OwenView's weekly run; three disabled legacy tasks remain. One email session ended with work unfinished, but a newer daily email task now covers that work and its last run succeeded. · Fix: report-only per `policy.md` (other agents' tasks are not OwenView's to edit); owner notified with the proposed consolidation. · Prevention: daily supervision pass flags duplicates and failed runs.

## 2026-12-15 — Fresh scheduled-task sessions lack supervision and GitHub tools
- **Symptom:** two test fires of the fresh-session daily watch could not supervise or check CI. Run 1 had `list_triggers` but no `list_sessions`, and `gh api` returned 403. Run 2 had none of the claude-code-remote listing tools and no `add_repo`, and GitHub returned 403 to both `gh` and `curl`. Drift and tests ran fine both times.
- **Cause (inferred):** sessions spawned by a scheduled task get a varying tool set and no repo attachment, so the proxy blocks GitHub.
- **Fixes tried:** (1) call `add_repo` in the prompt, with a fallback to the public API through `curl`; this failed (tool absent, proxy 403). (2) Bind the routines to the setup session, which has every tool; this was adopted. The fresh-session tasks are disabled, not deleted.
- **Residual risk:** if the setup session is archived or reclaimed, bound runs may not fire. The weekly report should flag a missed run.

## 2026-12-17 — Account-synced plugin reported as drift
- **Symptom:** the daily watch's `drift.py --live` reported "installed plugin not in registry: vault-repair".
- **Cause (verified):** `vault-repair@synced` comes from the owner's claude.ai account (scope `synced`, under `~/.claude/plugins/synced/`). install.sh doesn't install it, so the registry has no entry for it.
- **Fix:** drift.py now reports synced plugins as a warning ("external, not managed by claude-env") instead of drift. Plugins installed at user scope still count as drift. Covered by two new `--live` tests that use a fake `claude` binary.

## 2026-12-20 — Figma MCP server blocked by the cloud network
- **Symptom:** at every session start, and during each `turn-cost.sh` run, the agent proxy rejected `mcp.figma.com:443` (HTTP 403, "this session's network settings don't allow this host"). The figma server never connects.
- **Cause (verified):** PR 8 added the remote Figma server to `install.sh`, but the Default cloud environment allows only `mcp.context7.com` and two Patrick hosts.
- **Fix:** none applied. Changing environment settings is the owner's call under policy.md. Options: allow `mcp.figma.com` (then sign in once with `/mcp`), or remove the server from `install.sh` until it's needed. Backlog item 7.
- **Impact:** low. The failed connect is retried in the background; tokens are unchanged (the figma server is absent from the measured runs either way).

## 2026-12-24 → 12-28 — Account usage limits stopped every bound task
- **Symptom:** from 2026-12-24 23:14 UTC, runs in bound sessions ended at once with "You've hit your 5-hour limit", then "weekly limit · resets Dec 28, 2pm (UTC)" (verified from one session's run results). OwenView's own daily watches (Dec 25–28) and weekly run (Dec 27) queued unread and were only processed on 2026-12-29. Patrick's one-week check, two grading checks and the Dec 28 weekly review didn't run.
- **Cause (verified):** account-wide usage limit. Long-lived bound sessions carry large contexts (one Patrick session re-reads ~340K tokens per scheduled check), so frequent scheduled runs spend the shared budget fast.
- **Fix:** none possible from OwenView (other agents' tasks are read-only; plan limits are the owner's). Backlog item 8 lists the options. The one-shot checks that hit the limit ended with the limit message and won't fire again (lost, not delayed); the task list says the Dec 28 weekly review is still queued in its session and starts with that session's next message or run.
- **Detection gap:** while the limit lasted, OwenView itself couldn't run, so no alert went out. Nothing inside the account can watch for this; the owner sees the limit message in the app.
