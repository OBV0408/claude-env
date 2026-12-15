#!/usr/bin/env bash
# Static health + cost report for a GitHub repo. Never executes the repo's code.
# Usage: repo-health.sh OWNER/REPO [--keep]
set -uo pipefail
R=${1:?OWNER/REPO}
D=$(mktemp -d "${TMPDIR:-/tmp}/repo-health.XXXXXX")
git clone -q --filter=blob:none --shallow-since="1 year ago" "https://github.com/$R" "$D/r" 2>/dev/null \
  || git clone -q --depth 50 "https://github.com/$R" "$D/r" || { echo "clone failed"; exit 1; }
cd "$D/r" || exit 1

echo "## $R"
echo "last commit: $(git log -1 --format='%cs (%cr)')"
echo "commits in last 90 days: $(git log --since='90 days ago' --oneline | wc -l)   (history may be truncated)"
echo "distinct authors in fetched history: $(git log --format='%ae' | sort -u | wc -l)"
lic=$(find . -maxdepth 1 -type f -iregex './\(licen[sc]e\|copying\).*' -printf '%f\n' | head -1)
echo "license: ${lic:-NONE FOUND} $( [[ -n $lic ]] && head -3 "$lic" | tr -s ' \n' ' ' | cut -c1-70)"
echo "tags (latest 3): $(git ls-remote --tags --refs origin 2>/dev/null | awk -F/ '{print $NF}' | sort -V | tail -3 | tr '\n' ' ')"

echo; echo "## Install surface"
ls package.json pyproject.toml setup.py Cargo.toml go.mod Dockerfile .claude-plugin/plugin.json .mcp.json 2>/dev/null | sed 's/^/  /'
[[ -f package.json ]] && jq -r '.scripts // {} | to_entries[] | select(.key|test("install|prepare")) | "  npm \(.key): \(.value)"' package.json
hooks=$(grep -rlE '"(SessionStart|SubagentStart|UserPromptSubmit|PreToolUse|PostToolUse|Stop)"' --include='*.json' . 2>/dev/null | grep -v '^./.git/' | head -8)
[[ -n $hooks ]] && { echo "  hook definitions (READ these before installing):"; echo "$hooks" | sed 's/^/    /'; }
grep -rlE 'curl[^|]*\|\s*(ba)?sh' --include='*.sh' --include='*.md' . 2>/dev/null | head -3 | sed 's/^/  curl|sh in: /'

python3 -I - "$PWD" <<'PY'
import os, re, sys
root = sys.argv[1]; n = 0; chars = 0; big = []
for dp, dns, fs in os.walk(root):
    dns[:] = [d for d in dns if d != '.git']
    if 'SKILL.md' in fs:
        t = open(os.path.join(dp, 'SKILL.md'), errors='ignore').read()
        m = re.match(r'---\n(.*?)\n---', t, re.S)
        if not m: continue
        d = re.search(r'^description:\s*(.*?)(?=^\w[\w-]*:|\Z)', m.group(1), re.S | re.M)
        n += 1; c = len(d.group(1)) if d else 0; chars += c
        big.append((len(t), os.path.relpath(dp, root)))
if n:
    print(f"\n## Skills: {n} SKILL.md files, ~{chars//4} always-on description tokens")
    print("  largest bodies (on-invoke cost):", ", ".join(f"{p} ~{s//4}t" for s, p in sorted(big)[-3:]))
PY
[[ ${2:-} == --keep ]] && echo "kept at $D/r" || rm -rf "$D"
