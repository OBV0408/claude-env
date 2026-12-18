#!/usr/bin/env bash
# Lints SKILL.md and agent frontmatter. Claude Code silently ignores unknown or
# misspelled fields, so typos here fail without any error at runtime.
# Usage: tests/test-frontmatter.sh   (exit 0 = clean)
cd "$(dirname "$0")/.." || exit 1
shopt -s nullglob
python3 -I - skills/*/SKILL.md agents/*.md <<'PY'
import re, sys
# Field sets from code.claude.com/docs/en/skills and /sub-agents (checked 2026-12-15).
SKILL = {"name", "description", "license", "allowed-tools", "metadata", "model",
         "disable-model-invocation", "user-invocable", "argument-hint", "when_to_use", "version"}
AGENT = {"name", "description", "tools", "disallowedTools", "model", "permissionMode", "maxTurns",
         "skills", "mcpServers", "hooks", "memory", "effort", "isolation", "background",
         "omitClaudeMd", "initialPrompt", "autoCompactWindow", "color"}
MODELS = {"sonnet", "opus", "haiku", "fable", "inherit"}
TOOLS = {"Bash", "Read", "Write", "Edit", "Glob", "Grep", "WebFetch", "WebSearch", "NotebookEdit",
         "Agent", "Task", "TodoWrite", "Skill", "ToolSearch"}
errs = 0
def err(p, m):
    global errs; errs += 1; print(f"FAIL {p}: {m}")
for p in sys.argv[1:]:
    t = open(p).read()
    m = re.match(r"---\n(.*?)\n---\n", t, re.S)
    if not m: err(p, "no frontmatter"); continue
    fm, key = {}, None
    for line in m.group(1).splitlines():  # flat YAML: "key: value" plus indented continuation lines
        kv = re.match(r"([A-Za-z_-]+):\s*(.*)$", line)
        if kv: key = kv.group(1); fm[key] = kv.group(2)
        elif key and line[:1] in " \t": fm[key] += " " + line.strip()
    fm = {k: v.strip().strip("'\"") for k, v in fm.items()}
    is_skill = p.endswith("SKILL.md")
    want = p.split("/")[-2] if is_skill else p.split("/")[-1][:-3]
    for k in fm.keys() - (SKILL if is_skill else AGENT): err(p, f"unknown field '{k}' (ignored at runtime)")
    if fm.get("name") != want: err(p, f"name '{fm.get('name')}' != '{want}'")
    if not re.fullmatch(r"[a-z0-9-]{1,64}", fm.get("name", "")): err(p, "name must be lowercase a-z0-9-, <=64")
    d = fm.get("description", "")
    if not 40 <= len(d) <= 1024: err(p, f"description length {len(d)} (want 40-1024)")
    if not is_skill:
        if fm.get("model") and fm["model"] not in MODELS and not fm["model"].startswith("claude-"):
            err(p, f"unknown model '{fm['model']}'")
        for tool in filter(None, (x.strip() for x in fm.get("tools", "").split(","))):
            if tool.split("(")[0] not in TOOLS and not tool.startswith("mcp__"): err(p, f"unknown tool '{tool}'")
    else:
        body_lines = t.count("\n") - m.group(0).count("\n")
        if body_lines > 500: err(p, f"body {body_lines} lines; move detail to references/ (keep < 500)")
print(f"{len(sys.argv)-1} files checked, {errs} problem(s)")
sys.exit(errs > 0)
PY
