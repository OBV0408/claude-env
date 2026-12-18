# OwenView architecture

Updated 2026-12-15. Update this whenever `registry.yaml` changes shape (new layer, new data flow).

```mermaid
flowchart TB
  user([User]) -->|prompts, /owenview| cc[Claude Code session<br/>cloud container or local]

  subgraph repo[claude-env repo · source of truth]
    claudemd[CLAUDE.md<br/>principles + safety]
    skills[skills/<br/>repo-orient · github-ops · tool-evaluation · env-audit<br/>session-handoff · owenview · skill-scanner* · gha-security-review*]
    agents[agents/<br/>researcher · test-runner]
    frag[settings.fragment.json<br/>ask/deny guardrails]
    inst[install.sh]
    ov[(owenview/<br/>registry.yaml · backlog · incidents<br/>research · reports · architecture)]
    tests[tests/ + .github/workflows/check.yml]
  end

  setup[Cloud env setup script] -->|clone/pull + run| inst
  inst -->|symlink| home[~/.claude<br/>skills · agents · settings.json · CLAUDE.md]
  inst -->|claude plugin install| plugins[Plugins<br/>superpowers · serena · playwright · claude-md-management<br/>pyright-lsp · session-report · ponytail]
  home --> cc
  plugins --> cc
  plugins -->|MCP| mcp[Serena LSP · Playwright browser]

  cc -->|Agent tool| agents
  cc -->|reads/writes| ov
  ov -->|drift.py| home
  ov -->|drift.py --live| plugins
  tests -->|CI on push/PR| gh[(GitHub OBV0408/claude-env)]
  cc -->|gh api REST, branch push, PR| gh
  agents -->|WebSearch/WebFetch| web[(Web sources)]
```
`*` vendored from getsentry/skills@c6bfe45 (Apache-2.0).

## Single points of failure
- **The repo itself**: everything installs from it. Mitigated by GitHub hosting and CI; no second remote.
- **Cloud setup script**: lives in the environment settings, not in the repo; if it breaks, new sessions start without skills. Not testable from here (inferred).
- **Third-party marketplaces** (ponytail): `install.sh` installs latest, not a pinned SHA.
- **Persistence**: nothing runs between sessions unless a scheduled task exists. None does.
