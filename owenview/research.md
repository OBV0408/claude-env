# Research log
Template: ## Topic — YYYY-MM-DD
Sources (URL, date) · Findings · Confidence · Changed what (or "no change, kept for reference")

## Skills and subagents survey — 2026-12-15
Sources: see `docs/research/2026-12-15-skills-and-agents.md` (Anthropic skill best practices, sub-agents docs, multi-agent and context-engineering posts, getsentry/trailofbits/mattpocock skill repos measured with `repo-health.sh`). · Findings: description tokens are the always-on cost; frontmatter typos are silently ignored; subagents ≈ 4–15× tokens. · Confidence: high for docs/measured items, medium for community reports. · Changed: added frontmatter lint, test-runner agent, session-handoff, vendored 2 Sentry skills; rejected pack-wide installs.

## Per-turn token cost — 2026-12-15
Source: `skills/env-audit/scripts/turn-cost.sh`, paired runs in one container. · Findings: 32,201 tokens/turn total; this repo's skills+agents 1,367; all skills ≈ 4.1k. · Confidence: high (identical repeat runs; paired). · Changed: no cut yet; ponytail decision queued (backlog 5).
