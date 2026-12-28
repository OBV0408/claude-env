# claude-env

A portable, measured Claude Code setup: few always-on tokens, strong GitHub/research/dev workflows, guardrails on destructive actions.

```bash
git clone https://github.com/OBV0408/claude-env ~/claude-env && ~/claude-env/install.sh     # idempotent; backs up first
```

## Architecture

| Layer | What | Always-on cost |
|---|---|---|
| `CLAUDE.md` (user) | Operating principles, token discipline, safety rules. No procedures. | ~450 tok |
| Custom skills | `repo-orient`, `github-ops`, `tool-evaluation`, `env-audit`, `session-handoff`, `owenview`: procedures + scripts, loaded on trigger | ~590 tok (descriptions) |
| Vendored skills (getsentry/skills @ c6bfe45, Apache-2.0, unmodified) | `skill-scanner` (security scan of a skill before installing), `gha-security-review` (GitHub Actions exploitation review) | ~175 tok |
| Skill packs (third-party, MIT, pinned by `install.sh` `SKILL_PACKS`) | `design-taste-frontend` (Leonxlnx/taste-skill @ `952435f`): frontend design judgment + headless-Chrome checks. 30 Blender skills (RobLe3/cc-blender-skill @ `a2634b5`), entry point `/text-to-blender`; they need Blender + a Blender MCP on the same machine. Skip with `--no-external` | ~3.6k tok (descriptions) |
| Agents | `researcher`: isolated multi-source research, returns a cited brief (Sonnet). `test-runner`: runs noisy tests/builds, returns only failures (Haiku) | ~170 tok |
| Tests / CI | `tests/test-install.sh` (installer in a throwaway config dir), `tests/test-frontmatter.sh` (catches silently-ignored frontmatter typos), shellcheck; run by `.github/workflows/check.yml` | 0 |
| Plugins (official marketplace) | superpowers, claude-md-management, pyright-lsp, session-report | Superpowers ~2.1k measured (descriptions + SessionStart injection); MCP tool names ~0.7k; others ~0.25k |
| Plugin (third-party, MIT) | ponytail (DietrichGebert/ponytail): "lazy senior dev" ruleset (YAGNI, stdlib first, smallest diff) + `/ponytail-review`, `-audit`, `-debt`, `-gain`, `-help` | ~1k tok SessionStart injection + skill descriptions |
| Design stack (trial, pinned by commit; added 2026-12-16) | `design-taste-frontend` skill pack (see above), `emil` (Emil Kowalski's 22 UI/animation skills), `impeccable` (design vocabulary, `/impeccable audit|critique|polish…`, review agents; hooks on session start, edits and stop), Figma MCP (`https://mcp.figma.com/mcp`, sign in once with `/mcp`). Playwright MCP covers the "look at it and fix it" step | ~3k tok estimated from description sizes (not measured) |
| MCP servers (user scope, pinned by `install.sh`) | Serena @ `15c49a3` (git commit), Playwright MCP `0.0.87`. Replaced the official serena/playwright plugins, which ran git HEAD / `@latest` on every start. Tool names are `mcp__serena__*`, `mcp__playwright__*` | unchanged (same servers) |
| Agent usage hooks | `scripts/agent-usage.py`: warns an agent once per 200K tokens of context (`AGENT_USAGE_WARN`) and feeds the Home Screen widget | 0 until a warning, then ~80 tok |
| Permissions | `ask` on force-push, hard reset, branch -D, PR merge, repo/release delete, secrets, DELETE calls; `deny` reading .env/keys | 0 |

**Measured (2026-12-15, `turn-cost.sh`, paired runs):** 32,201 input tokens per turn with everything installed; this repo's skills and agents account for 1,367 of them, and all skills (incl. plugins and org-synced) ≈ 4.1k. Claude Code's own baseline drifts between runs (25k→29k within an hour earlier the same day), so only compare paired measurements. Details: `owenview/reports/2026-12-15.md`.

Built-ins already cover code review (`/code-review`), security review (`/security-review`), skill authoring (`skill-creator`), and narrative research reports (`deep-research`), so this repo doesn't duplicate them.

**Navigation order:** Serena symbols → ripgrep → read ranges. **Docs:** official docs → library source. **Browser:** Playwright MCP (snapshots written to files, not dumped into context).

## Agents widget (iPhone, iPad, Mac desktop)

Shows which local Claude Code agents are working, their current step, each one's share of today's usage and its context size. Hooks write one small JSON file to your own iCloud Drive; no Claude calls, no server.

1. iPhone: install [Scriptable](https://apps.apple.com/us/app/id1405459188), open it once, with iCloud Drive on.
2. Mac: run `~/claude-env/install.sh`, then use Claude Code as usual. If macOS asks to let it access iCloud Drive, allow it.
3. iPhone: add a Scriptable widget, hold it, Edit Widget, Script: **Claude Agents**.
4. Mac desktop: System Settings > Desktop & Dock > Use iPhone widgets, then Edit Widgets on the desktop.

Limits: only agents that run on that Mac (Remote Control sessions included), not cloud sessions. iOS decides when a widget redraws, often every 5 to 15 minutes. Share weights tokens by price (output 5x, cache reads 0.1x) and treats all models alike. The table in a terminal: `python3 ~/.claude/agent-usage.py`.

## Verification (2026-12-14, cloud container)

| Item | Status | Evidence |
|---|---|---|
| Serena MCP | verified | LSP `find_symbol('Calc/mul')` returned the method body; Claude Code health: Connected |
| Playwright MCP | verified | navigate → snapshot → click changed DOM; health: Connected |
| Skill triggering | verified | 6/6 headless prompts (5 positive, 1 negative control) picked the intended skill |
| `orient.sh`, `repo-health.sh` | verified | run on github-mcp-server, serena, superpowers |
| `pr-context.sh`, `ci-failures.sh` | logic verified on fixtures | no live GitHub access in the test session |
| `install.sh` | verified | `tests/test-install.sh`: 20 checks incl. merge, backups, idempotency, `--copy` refresh (2026-12-15) |
| `test-runner` agent | verified | headless pass + planted-failure runs, ~$0.04 each; needs commands allowed verbatim (2026-12-15) |
| `skill-scanner`, `gha-security-review` | verified | 5/5 routing prompts incl. a `tool-evaluation` control; scanner flagged a planted malicious skill (2026-12-15) |
| `session-handoff` triggering | verified | 4/4 headless prompts (3 positive, 1 negative) (2026-12-15) |

## Decisions and why

- **Everything Claude Code: not installed.** ~1,089 SKILL.md files ≈ 55k tokens of descriptions. Cherry-pick individual skills with `tool-evaluation` if needed.
- **pr-review-toolkit, security-guidance: removed after trial.** The first costs ~2k always-on tokens and overlaps `/code-review`. The second makes its own LLM calls on edits/commits; use `/security-review` on demand instead.
- **GitHub MCP server: not in the cloud default.** Cloud sessions already get GitHub through `gh api` (REST; GraphQL is blocked there) once GitHub is connected. Locally, add it with a fine-grained PAT (`claude plugin install github@claude-plugins-official`).
- **Matt Pocock skills: optional cherry-picks** (`grill-me`, `to-spec`, `improve-codebase-architecture`, `teach`). Good for design thinking and learning; overlaps Superpowers' brainstorming/planning.
- **Claude Code Action: per repository**, not global. Add `.github/workflows/claude.yml` (via `/install-github-app` locally) where you want @claude on PRs and issues.

- **Ponytail: installed (2026-12-15).** Reviewed before installing: MIT; its hooks are local Node scripts (SessionStart/SubagentStart inject the ruleset, UserPromptSubmit tracks the mode level); the only network call is an opt-in webhook (empty by default). It writes a per-project task ledger to `~/.config/ponytail/band/` after each turn by default. Turn that off with `/plugin configure ponytail@ponytail`. Switch levels with `/ponytail lite|full|ultra`. **Pinned to v5.4.0 by commit `4b36f09`** (a tag can be moved; a commit can't), so updates and refreshes don't change it. To upgrade: review the new release with the `tool-evaluation` skill, then change the commit id in both `install.sh` (`EXTRA`) and `settings.fragment.json` (`ref`). The installer reinstalls any copy from another commit and keeps your Ponytail options.

## Maintenance
Before committing: `shellcheck -S warning install.sh tests/*.sh skills/*/scripts/*.sh && bash tests/test-install.sh && bash tests/test-frontmatter.sh`. Research notes live in `docs/research/`.

Run the `env-audit` skill monthly. Record changes in `CHANGELOG.md`.
