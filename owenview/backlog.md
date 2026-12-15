# OwenView backlog
Ranked by the charter's priority order (§16). Columns: impact · cost · risk · how we'll know it worked. Done items move to the latest report.

1. **Scheduled weekly OwenView run** (charter §13) · high · low · low (spends usage weekly) · AWAITING AUTHORIZATION: user approves; a run produces `reports/<date>.md` without being asked.
2. **Pin the MCP servers that run `@latest`** (`npx @playwright/mcp@latest`, `uvx --from git+…serena`) · high (security §1) · med · med · they come from official-marketplace plugin configs; research whether a user-level `mcpServers` entry with the same name can override a plugin's server with a pinned version. Ponytail pinning is DONE (see report addendum).
3. **Confirm Serena indexes Python** after next server start (`.serena/project.yml` now lists python) · low · low · low · `s.lsp.get_symbols_overview("skills/owenview/scripts/drift.py")` returns symbols.
4. **Decide on ponytail** (trial, ~1k tokens/turn and per subagent) · med · low · low · paired turn-cost with/without + a week of use; keep or remove with reason recorded.
5. **Release/changelog helper** (gap found in research) · low · med · low · only if CHANGELOG upkeep becomes a repeated chore.
