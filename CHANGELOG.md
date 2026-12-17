# Changelog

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

## 2026-12-17
- install.sh: fetch third-party skill packs pinned to reviewed commits (`--no-external` to skip).
  Added taste-skill `design-taste-frontend` @952435f and cc-blender-skill (30 skills) @a2634b5.
  Both MIT; scripts reviewed (no credential access, no destructive ops; taste launches headless
  Chrome locally, one optional map-bake script queries OpenStreetMap Overpass).
