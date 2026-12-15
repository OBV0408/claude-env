# Changelog

## 2026-12-15 — email-ops skill + email-triage agent
- `skills/email-ops/`: Email Operations Manager procedure, taxonomy, record schema, and `emaildb.py` (stdlib SQLite: emails+FTS5, contacts, tasks, conversations, deadlines, subscriptions, rules, security flags, audit log, sync cursor; daily report).
- `agents/email-triage.md`: read-only Gmail batch classifier (Sonnet) that writes schema JSON for `emaildb.py ingest`.
- Data lives at `$EMAIL_OPS_DB` (default `~/.email-ops/email.db`), never in this repo.
- Verified: fixture ingest is idempotent; deadlines without a source are rejected; corrections lock records and propose rules; live run ingested 4 parallel audits (64 emails, 26 tasks, 13 deadlines, 87 senders).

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

## 2026-12-15 — env-audit
- Measured real cost: our additions add ~4.5k input tokens per turn (paired runs +4.4k/+4.6k); Superpowers ~2.1k of it, MCP tool names ~0.7k. README's earlier ~2.9k estimate was low. Claude Code's own baseline drifts (25k→29k within an hour): compare paired runs only.
- No over-triggering: 3 trivial prompts fired nothing; debugging prompt fired systematic-debugging; CI prompt fired github-ops. Serena and Playwright healthy.
- Fixed: install.sh never updated an existing ~/.claude/CLAUDE.md, so repo edits (Context7 removal) didn't reach it. It now updates unmodified copies of earlier versions (matched against git history) and keeps user-edited ones.
- Added env-audit/scripts/turn-cost.sh for paired per-turn token measurement.
- Open: the setup script's fresh-container path is still unproven (this container was resumed, so it didn't run).
- Fixed tool-evaluation/repo-health.sh: it only found hooks in files named hooks.json and missed Ponytail's (declared through plugin.json under other names). It now detects hook definitions by event name in any JSON file.
