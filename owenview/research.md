# Research log
Template: ## Topic — YYYY-MM-DD
Sources (URL, date) · Findings · Confidence · Changed what (or "no change, kept for reference")

## Skills and subagents survey — 2026-12-15
Sources: see `docs/research/2026-12-15-skills-and-agents.md` (Anthropic skill best practices, sub-agents docs, multi-agent and context-engineering posts, getsentry/trailofbits/mattpocock skill repos measured with `repo-health.sh`). · Findings: description tokens are the always-on cost; frontmatter typos are silently ignored; subagents ≈ 4–15× tokens. · Confidence: high for docs/measured items, medium for community reports. · Changed: added frontmatter lint, test-runner agent, session-handoff, vendored 2 Sentry skills; rejected pack-wide installs.

## Per-turn token cost — 2026-12-15
Source: `skills/env-audit/scripts/turn-cost.sh`, paired runs in one container. · Findings: 32,201 tokens/turn total; this repo's skills+agents 1,367; all skills ≈ 4.1k. · Confidence: high (identical repeat runs; paired). · Changed: no cut yet; ponytail decision queued (backlog 5).

## 2026-12-15 — Tools in scheduled-task sessions
- **Observed (verified):** the inbox-cleaner scheduled task stores `mcp_connections`, including Claude_Code_Remote. OwenView's fresh-session tasks stored none, and their runs lacked `list_sessions` and GitHub access.
- **Alternative to binding (untested):** recreate the fresh-session tasks with `create_trigger(connectors=["Claude_Code_Remote"])`. That would give each run its own session instead of growing the setup session's context. GitHub may still need the repo attached to that session. Test this before switching, if the setup session is ever archived.

## Design workflow for AI-built websites — 2026-12-16
Sources: a short design-workflow video the owner shared (4 steps: design references, design vocabulary skills, Figma MCP, browser self-check); https://github.com/Leonxlnx/taste-skill, https://github.com/emilkowalski/skills, https://github.com/pbakaus/impeccable (READMEs, plugin manifests, hook files read 2026-12-16). · Findings: all three ship Claude Code plugin marketplaces; licenses MIT/MIT/Apache-2.0; Impeccable is the only one with always-on hooks. · Confidence: high for what the code does, unmeasured for benefit. · Changed: design stack added as trial (backlog 6).
