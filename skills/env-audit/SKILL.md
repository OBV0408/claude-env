---
name: env-audit
description: Audit and tune the Claude Code environment itself — installed plugins, skills, MCP servers, hooks, CLAUDE.md files, permissions — for redundancy, stale integrations, and token cost, then propose ranked improvements. Use when asked to "audit/optimize my Claude setup", "why is my context so full", "which plugins should I remove", "review my CLAUDE.md", or periodically (monthly) as housekeeping.
---

# Environment audit

Measure first, then change the least that gives the most. Back up any config before editing it (`~/.claude/backups/`).

## 1. Inventory and cost
```bash
claude plugin list
for p in $(claude plugin list 2>/dev/null | grep -oE '[A-Za-z0-9_.-]+@[A-Za-z0-9_.-]+' | sed 's/@.*//'); do printf '%-24s' "$p"; claude plugin details "$p" 2>/dev/null | grep -E 'Always-on:' ; done
claude mcp list            # health of every MCP server
ls ~/.claude/skills ~/.claude/agents 2>/dev/null
wc -w ~/.claude/CLAUDE.md ./CLAUDE.md 2>/dev/null   # aim: < ~600 words each
```
In a session, `/context` shows the live breakdown; the `session-report` plugin shows token/cache usage over past sessions.

**Measure, don't sum.** Component estimates undercount (2026-12-15: estimated ~2.9k, measured ~4.4k). Run `bash scripts/turn-cost.sh` (relative to this skill's folder) for the real per-turn input tokens; rerun with one plugin disabled, or with `--strict-mcp-config --mcp-config '{"mcpServers":{}}'`, to price each part. Restore anything you disable. Claude Code's own baseline drifts over time, so compare **paired runs made back to back**, never against an old number. Last paired delta for this repo's additions: ~4.5k tokens per turn (2026-12-15).

## 2. Find waste
- **Overlap**: two things doing one job (e.g. a review plugin + built-in `/code-review`; several browser MCPs). Keep the cheaper or the more capable, not both.
- **Hidden cost**: SessionStart/UserPromptSubmit hooks that emit `additionalContext` (run them by hand to see output size); hooks that make their own LLM calls (usage spend).
- **Dead weight**: plugins/skills not triggered in recent sessions; MCP servers failing health checks; CLAUDE.md lines that restate defaults or describe procedures (move those into a skill).
- **Mis-triggering**: skills firing on unrelated prompts, or failing to fire — tighten the `description`.

## 3. Find gaps
Recurring manual work in recent sessions (same commands typed repeatedly, same explanation given twice) → candidate skill, hook, or script. New releases of installed tools → check changelogs for breaking changes. Use the `tool-evaluation` skill for any candidate.

## 4. Report
Group into: safe now / needs approval / optional. For each: change, expected effect (tokens or reliability), evidence. Apply safe ones, verify (`claude mcp list`, a trigger test prompt), and record the date and the changes in the claude-env repo's CHANGELOG.
