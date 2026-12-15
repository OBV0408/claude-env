---
name: tool-evaluation
description: Evaluate a library, framework, MCP server, Claude Code plugin, skills pack, or GitHub repo before adopting it — maintenance, license, security posture, real capability, and context/token cost — and compare alternatives. Use when asked "should I use X", "X vs Y", "is this repo any good", "evaluate this MCP server/plugin", or before installing any third-party tool.
---

# Tool evaluation

Evidence over READMEs. Clone and inspect; run it if you can; measure its cost.

## 1. Gather facts (cheap first)
- `bash scripts/repo-health.sh OWNER/REPO` (path relative to this skill's folder) — shallow-clones into a fresh temp dir and reports last commit date, commit cadence, license, contributors in recent history, release tags, manifest and install method, and, for skills/plugins, the count and always-on description tokens of SKILL.md files. It does not execute the repo's code.
- Read the source for the claim that matters (e.g. "semantic search" → find the actual indexer). Note mismatches with the README.

## 2. Security review before running anything
- Skills or plugins: run the `skill-scanner` skill on each skill dir first (static; flags injection, exfiltration, dangerous code). Its script misses concealment phrasing and broad `allowed-tools`, so still read SKILL.md bodies.
- What does install execute? (`postinstall`, setup hooks, `curl | sh`, SessionStart hooks.) Hooks run on every session; read them.
- What does it send where? (telemetry, remote APIs, LLM calls that spend usage, tokens it needs and their scopes.)
- Pinning: prefer a commit SHA or a registry version over `@latest`/`main` for anything with hooks or credentials.
- Prefer vendors' official distributions (e.g. the `claude-plugins-official` marketplace) over forks.

## 3. Test it for real
- Run it in a sandboxed dir with a toy project; exercise the one capability you want. MCP servers: initialize → `tools/list` (count tools and schema size) → one real `tools/call`.
- For plugins, `claude plugin details NAME` gives always-on vs on-invoke tokens, but verify hooks yourself: a SessionStart hook that prints `additionalContext` is real context cost even if labeled otherwise.

## 4. Decide
Write a short table: capability gained, overlap with what's already installed, always-on tokens, risk, maintenance. Recommend **adopt / adopt selectively (name the parts) / skip**, and say what you verified vs inferred. Large skill packs: cherry-pick the few skills you need rather than installing all.
