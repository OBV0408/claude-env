# Changelog

## 2026-12-15 — OwenView skill
- Added `skills/owenview/` (on-demand, ~630-word SKILL.md) with the user's full master prompt kept verbatim in `references/master-prompt.md` (section titles marked as headings).
- Added `owenview/` records: registry.yaml (seeded from the live environment), backlog.md, incidents.md, research.md, reports/.
- Adjusted from the charter: CLAUDE.md safety rules win over "highest permissions"; no claim of between-session monitoring without a scheduled trigger; token metrics only from /context and session-report; no separate OwenView repo (claude-env is the environment repo); first run produces inventory + roadmap rather than all ten deliverables.
- Cost: nothing always-on except the skill's one-line description.

## 2026-12-15 — Ponytail added
- install.sh adds the `DietrichGebert/ponytail` marketplace and installs `ponytail@ponytail` (v5.4.0); settings.fragment.json registers the marketplace.
- Verified: the installer stays idempotent (the second run reports it present); a headless session lists the ponytail skills and gets the "PONYTAIL MODE ACTIVE — level: full" injection.
- Cost: ~3.9 KB (~1k tok) injected at SessionStart and into every subagent.

## 2026-12-14 — initial audit
- Added skills: repo-orient, github-ops (REST-only), tool-evaluation, env-audit; agent: researcher.
- Plugins kept: superpowers, serena, playwright, context7, claude-md-management, pyright-lsp, session-report.
- Plugins trialed and removed: pr-review-toolkit (2k always-on tokens, overlaps /code-review), security-guidance (extra LLM calls; /security-review on demand instead).
- Rejected: everything-claude-code wholesale install (~55k tokens of skill descriptions).
- Cloud Default environment: setup script reinstalls the plugin set; allowed host mcp.context7.com; Context7 key saved but rejected as invalid — replace in environment settings.

## 2026-12-14 — persistence
- Repo published at github.com/OBV0408/claude-env.
- Cloud Default environment setup script now clones/pulls this repo into ~/claude-env and runs install.sh (skills, agent, guardrails, CLAUDE.md, 7 plugins). Tested from an empty home: ~16s, rerun is a no-op.

## 2026-12-14 — Context7 dropped
- Removed context7 from install.sh and docs. The saved key was rejected (HTTP 401) and anonymous access is over quota from cloud egress. Revisit with a freshly generated key; the plugin is still in the official marketplace.
