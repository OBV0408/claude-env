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
