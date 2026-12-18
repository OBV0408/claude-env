#!/usr/bin/env python3
"""OwenView drift check: does owenview/registry.yaml match reality?

Usage: drift.py [--live] [--root REPO] [--today YYYY-MM-DD]
  repo mode (default, CI-safe): registry schema, and every skill/agent in the repo
      is registered and every registered repo skill/agent exists.
  --live: also compare installed plugins (`claude plugin list --json`) and the
      skills/agents linked into ~/.claude against the registry.
Exit 0 = no drift (stale entries are warnings), 1 = drift or schema error, 2 = can't run.
"""
import argparse, datetime as dt, json, os, pathlib, subprocess, sys

try:
    import yaml
except ImportError:
    sys.exit("drift.py needs PyYAML: pip install pyyaml (or: uv run --with pyyaml drift.py)")

STATUS = {"active", "trial", "archived", "broken", "unknown", "design", "retired"}
STALE_DAYS = 30


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--live", action="store_true")
    ap.add_argument("--root", help="claude-env checkout (default: the repo this script lives in, else $CLAUDE_ENV_DIR, else ~/claude-env)")
    ap.add_argument("--today", default=dt.date.today().isoformat())
    a = ap.parse_args()
    # A --copy install puts this script under ~/.claude/skills, away from the repo, so fall back.
    candidates = [a.root] if a.root else [pathlib.Path(__file__).resolve().parents[3], os.environ.get("CLAUDE_ENV_DIR"), pathlib.Path.home() / "claude-env"]
    root = next((pathlib.Path(c) for c in candidates if c and (pathlib.Path(c) / "owenview" / "registry.yaml").exists()), pathlib.Path(candidates[0]))
    reg_path = root / "owenview" / "registry.yaml"
    if not reg_path.exists():
        print(f"no registry at {reg_path}"); return 2
    reg = yaml.safe_load(reg_path.read_text()) or {}
    today = dt.date.fromisoformat(a.today)
    drift, warn = [], []

    # Schema: every entry has id + known status; ids unique; dates parse.
    seen = set()
    for section, items in reg.items():
        for e in items or []:
            if not isinstance(e, dict) or "id" not in e:
                drift.append(f"schema: entry without id in '{section}': {e}"); continue
            i = e["id"]
            if i in seen: drift.append(f"schema: duplicate id {i}")
            seen.add(i)
            if e.get("status") not in STATUS:
                drift.append(f"schema: {i} status '{e.get('status')}' not in {sorted(STATUS)}")
            lv = e.get("last_verified")
            if lv is not None:
                try:
                    age = (today - dt.date.fromisoformat(str(lv))).days
                    if age > STALE_DAYS: warn.append(f"stale: {i} last_verified {lv} ({age} days)")
                except ValueError:
                    drift.append(f"schema: {i} last_verified '{lv}' is not YYYY-MM-DD")

    def ids(section, prefix):
        return {e["id"][len(prefix):]: e for e in reg.get(section) or [] if isinstance(e, dict) and str(e.get("id", "")).startswith(prefix)}

    reg_skills, reg_agents = ids("skills", "skill."), ids("agents", "agent.")
    repo_skills = {p.parent.name for p in root.glob("skills/*/SKILL.md")}
    repo_agents = {p.stem for p in root.glob("agents/*.md")}
    for s in sorted(repo_skills - reg_skills.keys()): drift.append(f"unregistered skill in repo: skills/{s}")
    for s in sorted(reg_skills.keys() - repo_skills):
        if reg_skills[s].get("status") not in ("archived", "retired") and not reg_skills[s].get("external"):
            drift.append(f"registered skill missing from repo: skill.{s}")
    for g in sorted(repo_agents - reg_agents.keys()): drift.append(f"unregistered agent in repo: agents/{g}.md")
    for g in sorted(reg_agents.keys() - repo_agents):
        if reg_agents[g].get("status") not in ("archived", "retired"):
            drift.append(f"registered agent missing from repo: agent.{g}")

    if a.live:
        try:
            out = subprocess.run(["claude", "plugin", "list", "--json"], capture_output=True, text=True, timeout=90).stdout
            # @builtin plugins ship with Claude Code itself; not ours to register.
            plist = json.loads(out)
            live = {p["id"].split("@")[0]: p for p in plist if not p["id"].endswith("@builtin")}
            # Account-synced plugins come from the owner's claude.ai account, not from install.sh.
            for p in plist:
                if p.get("scope") == "synced": live.pop(p["id"].split("@")[0], None); warn.append(f"account-synced plugin: {p['id'].split('@')[0]} (external, not managed by claude-env)")
        except (OSError, ValueError, subprocess.TimeoutExpired) as ex:
            print(f"live plugin check failed: {ex}"); return 2
        reg_plugins = ids("plugins", "plugin.")
        for p in sorted(live.keys() - reg_plugins.keys()): drift.append(f"installed plugin not in registry: {p} ({live[p].get('version')})")
        for p in sorted(reg_plugins.keys() - live.keys()):
            if reg_plugins[p].get("status") not in ("archived", "retired"): drift.append(f"registered plugin not installed: plugin.{p}")
        for p in sorted(live.keys() & reg_plugins.keys()):
            if not live[p].get("enabled"): drift.append(f"plugin installed but disabled: {p}")
            rv = reg_plugins[p].get("version")
            if rv and str(rv) != str(live[p].get("version")): warn.append(f"version: plugin.{p} registry {rv} != installed {live[p].get('version')}")
        cfg = pathlib.Path(os.environ.get("CLAUDE_CONFIG_DIR", pathlib.Path.home() / ".claude"))
        try:  # pinned plugins: registry sha must match what is actually installed
            inst = json.loads((cfg / "plugins" / "installed_plugins.json").read_text()).get("plugins", {})
        except (OSError, ValueError):
            inst = {}
        for p, e in sorted(reg_plugins.items()):
            if e.get("sha") and p in live:
                got = {i.get("gitCommitSha") for i in inst.get(live[p]["id"], [])}
                if e["sha"] not in got:
                    drift.append(f"plugin.{p} pinned to {e['sha'][:7]} but installed {', '.join(sorted(g[:7] for g in got if g)) or 'unknown'} (run install.sh)")
        linked = {p.name for p in (cfg / "skills").iterdir() if (p / "SKILL.md").exists()} if (cfg / "skills").is_dir() else set()
        for s in sorted(repo_skills - linked):
            if reg_skills.get(s, {}).get("status") not in ("archived", "retired"):
                drift.append(f"repo skill not installed in {cfg}/skills: {s} (run install.sh)")
        # Pinned MCP servers: the user-scope config must contain the registry's pin string.
        cj = cfg / ".claude.json" if os.environ.get("CLAUDE_CONFIG_DIR") else pathlib.Path.home() / ".claude.json"
        try:
            servers = json.loads(cj.read_text()).get("mcpServers", {})
        except (OSError, ValueError):
            servers = {}
        for m, e in sorted(ids("mcp_servers", "mcp.").items()):
            if e.get("pin") and e.get("status") not in ("archived", "retired"):
                conf = servers.get(m)
                if conf is None: drift.append(f"mcp.{m} not in user MCP config {cj} (run install.sh)")
                elif e["pin"] not in json.dumps(conf): drift.append(f"mcp.{m} not pinned to {e['pin']}: {json.dumps(conf)[:120]}")
        agents_dir = cfg / "agents"
        live_agents = {p.stem for p in agents_dir.glob("*.md")} if agents_dir.is_dir() else set()
        for g in sorted(repo_agents - live_agents): drift.append(f"repo agent not installed in {agents_dir}: {g} (run install.sh)")

    for line in drift: print("DRIFT", line)
    for line in warn: print("WARN ", line)
    print(f"{len(seen)} registry entries; {len(drift)} drift, {len(warn)} warning(s){' (live)' if a.live else ''}")
    return 1 if drift else 0


if __name__ == "__main__":
    sys.exit(main())
