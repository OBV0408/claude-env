# OwenView backlog
Ranked by the charter's priority order (§16). Columns: impact · cost · risk · how we'll know it worked. Done items move to the latest report.

1. ~~Scheduled weekly OwenView run~~ · DONE 2026-12-15: scheduled task "OwenView weekly run" (trig_01KaLRJ4r55ZWYRzs5XPufqa), Sundays 02:42 UTC, fresh session each run, opens a "OwenView weekly report <date>" PR, never merges. Edit or pause it at https://claude.ai/code/routines/trig_01KaLRJ4r55ZWYRzs5XPufqa.
2. ~~Pin the MCP servers that run `@latest`~~ · DONE 2026-12-15 (option b): user-scope servers pinned in `install.sh`, plugins retired; `drift.py --live` checks the pins.
3. **Confirm Serena indexes Python** after next server start (`.serena/project.yml` now lists python) · low · low · low · `s.lsp.get_symbols_overview("skills/owenview/scripts/drift.py")` returns symbols.
4. **Decide on ponytail** (trial, ~1k tokens/turn and per subagent) · med · low · low · paired turn-cost with/without + a week of use; keep or remove with reason recorded.
5. **Release/changelog helper** (gap found in research) · low · med · low · only if CHANGELOG upkeep becomes a repeated chore.
6. **Measure and trim the design stack** (trial since 2026-12-16; ~3k tok/turn estimated) · med · low · low · paired `turn-cost.sh` with/without; disable skills that don't fit the owner's stack (e.g. `write-swift`, `animate-expo`, `ask-sonner`); watch whether Impeccable's hooks slow non-UI sessions.
