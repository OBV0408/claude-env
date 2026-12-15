# OwenView backlog
Ranked by the charter's priority order (§16). Columns: impact · cost · risk · how we'll know it worked. Done items move to the latest report.

1. **Scheduled weekly OwenView run** (charter §13) · high · low · low (spends usage weekly) · AWAITING AUTHORIZATION: user approves; a run produces `reports/<date>.md` without being asked.
2. **Pin third-party code that runs every session**: ponytail marketplace ref, `npx @playwright/mcp@latest`, `uvx git+…serena` · high (security §1) · med · med · research whether `claude plugin marketplace add` accepts a ref and whether plugin MCP configs can be overridden; done when `install.sh` installs a known SHA.
3. **End-to-end test of gha-security-review** on a deliberately vulnerable workflow fixture · med · low · low · it reports the pwn-request and expression injection and nothing on `check.yml`.
4. **Confirm Serena indexes Python** after next server start (`.serena/project.yml` now lists python) · low · low · low · `s.lsp.get_symbols_overview("skills/owenview/scripts/drift.py")` returns symbols.
5. **Decide on ponytail** (trial, ~1k tokens/turn and per subagent) · med · low · low · paired turn-cost with/without + a week of use; keep or remove with reason recorded.
6. **Release/changelog helper** (gap found in research) · low · med · low · only if CHANGELOG upkeep becomes a repeated chore.
