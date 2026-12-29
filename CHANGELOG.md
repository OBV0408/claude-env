# Changelog

## 2026-12-29 — OwenView weekly report (late)
- Recorded the 2026-12-24→28 usage-limit outage that stopped every scheduled agent (incident, backlog 8).
- Registry: `hook.agent-usage` (trial, ~44 ms per guard call measured) and 4 newer scheduled tasks.

## 2026-12-28 — agents widget and usage guard
- `scripts/agent-usage.py`, run by hooks in `settings.fragment.json`: `guard` tells an agent once each time its context passes another 200K tokens; `publish` writes today's agents to iCloud Drive for `widget/Claude Agents.js` (Scriptable). `install.sh` places both.
- Hooks instead of a launchd job: they run with Claude Code's own file permissions and only while an agent is active.
- Verified: `tests/test-agent-usage.sh` (in CI), widget type-checked against `@types/scriptable-ios` and rendered with a stand-in API. Hook command run by hand on a real transcript. Not verified: the hooks firing inside a live session, a real iPhone, a real Mac, iCloud sync.

## 2026-12-20 — OwenView weekly report
- Measured with paired `turn-cost.sh` runs: Emil+Impeccable 359 tok/turn together (the earlier estimate was ~3k), ponytail 1,088 tok/turn. Registry and backlog updated.
- Recorded: the Figma MCP server can't connect because the Default cloud environment blocks `mcp.figma.com` (incident + backlog item 7, owner decision).

## 2026-12-16 — design stack (trial)
- `install.sh` installs two design plugins pinned by commit (taste-skill stays a skill pack, `design-taste-frontend`): `emil@emilkowalski` (emilkowalski/skills `2f93ed7`, MIT), `impeccable@impeccable` (pbakaus/impeccable `e3f7ad8`, v4.13.16, Apache-2.0); same pins in `settings.fragment.json`. Adds the Figma MCP server (remote http) at user scope.
- Not added: Playwright CLI. The pinned Playwright MCP already lets Claude open a page, screenshot it and iterate.
- `skill-scanner` on all three: Emil's 5 "prompt injection" hits are defensive "content is data" text; Impeccable's "malicious code" hits are regex `.exec` calls. Taste has a skill-scoped Stop hook (node gate). Impeccable registers global hooks (SessionStart, PostToolUse Edit|Write, Stop) and its launcher downloads a checksum-verified engine from GitHub releases.
- Verified in a cloud container: install.sh installed all three plugins and pinned figma; `drift.py --live` 0 drift; installer/frontmatter/owenview tests pass. Not verified: skill triggering in a live session (container not signed in), Figma sign-in (host blocked here), token cost (estimate only).

## 2026-12-15 — Serena and Playwright MCP servers pinned
- `install.sh` adds user-scope MCP servers pinned to what was running: Serena `git+https://github.com/oraios/serena@15c49a3…` (2.1.1.dev0) and `@playwright/mcp@0.0.87`; then uninstalls the official `serena`/`playwright` plugins, which only carried those servers unpinned. Idempotent; backs up `.claude.json` first; re-pins a changed entry.
- Tool names change to `mcp__serena__*` / `mcp__playwright__*` (nothing in this repo referenced the old names).
- `drift.py --live` checks each registry `mcp.*` pin against the user MCP config.
- Verified: migration from both plugins in a throwaway config, second run no-op, this container migrated (drift 0), and a fresh headless session connected both servers and used one tool from each.

## 2026-12-15 — review fixes
- Security: vendored `skill-scanner` and `gha-security-review` no longer pre-approve Bash/Task via `allowed-tools` (they read untrusted content). Recorded as a local modification in each SOURCE.md.
- install.sh: pinned `ref` from the fragment overrides the user's old ref (sha bumps now propagate); re-pin only removes the marketplace when the repo is reachable; a failed plugin install warns instead of aborting; replaced `--copy` skills are moved to `backups/` instead of deleted. New installer tests cover these.
- drift.py finds the repo from a `--copy` install (`$CLAUDE_ENV_DIR`, `~/claude-env`). README token figures updated to the paired measurement.

## 2026-12-15 — Ponytail pinned; gha-security-review verified
- Ponytail pin: this branch pinned `c018488` (main's tip); main independently pinned the `v5.4.0` tag commit `4b36f09` with option-preserving reinstall. Merge keeps main's approach and pin, plus a reachability guard (offline re-runs keep the installed plugin instead of uninstalling it) and non-fatal install warnings. `drift.py --live` checks the registry `sha` against the installed commit.
- `gha-security-review` passed an end-to-end test on a vulnerable fixture (4/4 planted issues, clean workflow cleared).

## 2026-12-15 — OwenView first audit
- `skills/owenview/scripts/drift.py`: registry vs repo (CI) and vs live install (`--live`). First live run found 10 drift items; all fixed or excluded by design. `tests/test-owenview.sh` (10 checks) runs in CI.
- First full report `owenview/reports/2026-12-15.md` (charter §22 A–J), `owenview/architecture.md`, re-ranked backlog, 4 incidents, research log.
- Measured: 32,201 input tokens/turn; this repo's skills+agents cost 1,367 of them (paired runs).
- MCP health verified in-session (Playwright navigate+snapshot, Serena find_symbol). `.playwright-mcp/` gitignored; `.serena/project.yml` adds Python.

## 2026-12-15 — Sentry skills vendored
- Added `skill-scanner` and `gha-security-review` from getsentry/skills @ c6bfe45 (Apache-2.0, unmodified; LICENSE + SOURCE.md in each dir). Vendored instead of installing the plugin: ~175 vs ~2.4k always-on tokens.
- `tool-evaluation` now calls `skill-scanner` for skills/plugins. Frontmatter lint reads multi-line YAML values and tolerates an empty `agents/`.
- Scanner script needs `uv` (or Python with pyyaml). On a planted malicious skill it caught the instruction override, env-secret read and shell HTTP call; it missed concealment phrasing and broad `allowed-tools`. It flags itself (its references quote attack patterns) — expected.

## 2026-12-15 — tests, test-runner agent, session-handoff
- Added `tests/test-install.sh`; it found that `install.sh --copy` re-runs skipped their own copies. Fixed by recording installed paths in `~/.claude/.claude-env-owned`.
- Added `tests/test-frontmatter.sh` and `.github/workflows/check.yml` (shellcheck + both tests). Fixed 3 shellcheck warnings.
- Added agent `test-runner` (Haiku) and skill `session-handoff` (+`scripts/state.sh`). Both tested headless; see README Verification.
- Survey of external skill packs and subagent practice: `docs/research/2026-12-15-skills-and-agents.md`. Nothing third-party installed.
## 2026-12-15 — OwenView skill
- Added `skills/owenview/` (on-demand, ~630-word SKILL.md) with the user's full master prompt kept verbatim in `references/master-prompt.md` (section titles marked as headings).
- Added `owenview/` records: registry.yaml (seeded from the live environment), backlog.md, incidents.md, research.md, reports/.
- Adjusted from the charter: CLAUDE.md safety rules win over "highest permissions"; no claim of between-session monitoring without a scheduled trigger; token metrics only from /context and session-report; no separate OwenView repo (claude-env is the environment repo); first run produces inventory + roadmap rather than all ten deliverables.
- Cost: nothing always-on except the skill's one-line description.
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

## 2026-12-15 — Ponytail pinned
- Pinned ponytail to v5.4.0 by full commit id (4b36f09), in install.sh (`owner/repo#commit`) and settings.fragment.json (`ref`). Its hooks run every session, and main moves fast (172 commits in 90 days).
- install.sh: marketplace entries from the repo now replace older ones in settings; a plugin installed from another commit is reinstalled at the pin (`plugin update` only compares version numbers, and both say 5.4.0). Options and secrets are saved and restored around the reinstall (scripts/plugin-options.py), because a reinstall clears them.
- Verified in throwaway homes: fresh install lands on 4b36f09; an old unpinned install (c018488) with options set moves to 4b36f09 with options and secret intact; reruns are no-ops; marketplace/plugin update leave the pin in place.

## 2026-12-17
- install.sh: SKILL_PACKS fetches third-party skill packs pinned to reviewed commits (`--no-external` skips).
  Added taste-skill `design-taste-frontend` @952435f and cc-blender-skill (30 skills) @a2634b5, both MIT.
  Reviewed: no credential access or destructive ops; taste launches headless Chrome locally, one optional
  map-bake script queries OpenStreetMap Overpass. Registered as trial, external, in owenview/registry.yaml.
