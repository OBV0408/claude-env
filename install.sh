#!/usr/bin/env bash
# Idempotent installer for this Claude Code environment.
# - Backs up ~/.claude/settings.json and ~/.claude/CLAUDE.md before changing them.
# - Merges settings.fragment.json (union of permission rules; never removes yours).
# - Links skills/ and agents/ into ~/.claude (symlinks, so `git pull` updates them).
# - Installs the vetted plugin set from the official marketplace, plus ponytail (third-party, MIT).
# Usage: ./install.sh [--no-plugins] [--copy]   (--copy: copy instead of symlink)
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
C="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
PLUGINS=(superpowers serena playwright claude-md-management pyright-lsp session-report)
# Third-party plugins, pinned to a reviewed commit: "plugin@marketplace github-repo sha".
# To upgrade: review the new commit (tool-evaluation + skill-scanner), then change the sha here and in settings.fragment.json.
EXTRA=("ponytail@ponytail DietrichGebert/ponytail c01848810e995f356b91dfcf5d1d24fa8c5dda67")
MODE="link"; DO_PLUGINS=1
for a in "$@"; do case $a in --no-plugins) DO_PLUGINS=0;; --copy) MODE=copy;; esac; done

mkdir -p "$C/skills" "$C/agents" "$C/backups"
ts=$(date +%Y%m%d-%H%M%S)
for f in settings.json CLAUDE.md; do [[ -f "$C/$f" ]] && cp -a "$C/$f" "$C/backups/$f.$ts"; done

# Merge settings: dicts merge recursively, lists are unioned, existing scalars win.
python3 -I - "$C/settings.json" "$HERE/settings.fragment.json" <<'PY'
import json, os, sys
dst, frag = sys.argv[1], sys.argv[2]
cur = json.load(open(dst)) if os.path.exists(dst) else {}
def merge(a, b):
    for k, v in b.items():
        if isinstance(v, dict) and isinstance(a.get(k), dict): merge(a[k], v)
        elif isinstance(v, list) and isinstance(a.get(k), list): a[k] += [x for x in v if x not in a[k]]
        elif k == "ref": a[k] = v   # marketplace pins: ours must win, or a sha bump never reaches users
        else: a.setdefault(k, v)
    return a
json.dump(merge(cur, json.load(open(frag))), open(dst, "w"), indent=2)
print("settings merged ->", dst)
PY

# CLAUDE.md: install if absent; update if it is an unmodified copy of any earlier
# version of ours (matched against this repo's git history); otherwise keep it and report.
ours_before() {
  local h; h=$(git hash-object "$1" 2>/dev/null) || return 1
  git -C "$HERE" rev-list HEAD -- CLAUDE.md 2>/dev/null | while read -r c; do
    [[ $(git -C "$HERE" rev-parse "$c:CLAUDE.md" 2>/dev/null) == "$h" ]] && { echo y; break; }
  done | grep -q y
}
if [[ ! -f "$C/CLAUDE.md" ]]; then cp "$HERE/CLAUDE.md" "$C/CLAUDE.md"; echo "installed CLAUDE.md"
elif cmp -s "$HERE/CLAUDE.md" "$C/CLAUDE.md"; then :
elif ours_before "$C/CLAUDE.md"; then cp "$HERE/CLAUDE.md" "$C/CLAUDE.md"; echo "updated CLAUDE.md (previous copy in $C/backups)"
else echo "NOTE: $C/CLAUDE.md has your own edits; kept it (diff it against $HERE/CLAUDE.md)"; fi

OWN="$C/.claude-env-owned"   # paths this installer created (lets --copy re-runs refresh them)
place() { # src dst
  if [[ -e "$2" && ! -L "$2" ]] && ! grep -qxF "$2" "$OWN" 2>/dev/null; then echo "skip $2 (exists, not ours)"; return; fi
  if [[ -e "$2" && ! -L "$2" ]]; then mv "$2" "$C/backups/$(basename "$2").$ts"; else rm -f "$2"; fi
  if [[ $MODE == link ]]; then ln -s "$1" "$2"; else cp -r "$1" "$2"; fi
  grep -qxF "$2" "$OWN" 2>/dev/null || echo "$2" >>"$OWN"
}
for s in "$HERE"/skills/*/; do place "${s%/}" "$C/skills/$(basename "$s")"; done
for a in "$HERE"/agents/*.md; do place "$a" "$C/agents/$(basename "$a")"; done
echo "skills: $(ls "$HERE/skills" | tr '\n' ' ')  agents: $(ls "$HERE/agents" | tr '\n' ' ')"

if ((DO_PLUGINS)) && command -v claude >/dev/null; then
  claude plugin marketplace add anthropics/claude-plugins-official >/dev/null 2>&1 || true
  for p in "${PLUGINS[@]}"; do
    if claude plugin list 2>/dev/null | grep -q "$p@claude-plugins-official"; then echo "plugin $p: present"
    else claude plugin install "$p@claude-plugins-official" 2>&1 | tail -1 || echo "WARN: $p install failed; re-run install.sh"; fi
  done
  for e in "${EXTRA[@]}"; do
    read -r id repo sha <<<"$e"; mkt=${id#*@}
    cur=$(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1])).get(sys.argv[2],{}).get("source",{}).get("ref",""))' \
      "$C/plugins/known_marketplaces.json" "$mkt" 2>/dev/null || true)
    if [[ -d "$C/plugins/marketplaces/$mkt" && $cur != "$sha" ]] && ! git ls-remote --exit-code "https://github.com/$repo" HEAD >/dev/null 2>&1; then
      echo "WARN: can't reach $repo; leaving marketplace $mkt at '${cur:-unpinned}' (re-run install.sh later)"
    elif [[ -d "$C/plugins/marketplaces/$mkt" && $cur != "$sha" ]]; then
      # `marketplace add` won't change an existing marketplace's ref; re-add it (this uninstalls its plugins; reinstalled below).
      echo "re-pinning marketplace $mkt: '${cur:-unpinned}' -> ${sha:0:7}"; claude plugin marketplace remove "$mkt" >/dev/null 2>&1 || true
    fi
    claude plugin marketplace add "$repo#$sha" >/dev/null 2>&1 || true
    if claude plugin list 2>/dev/null | grep -q "$id"; then echo "plugin $id: present (pin target ${sha:0:7}; owenview drift.py --live checks the installed commit)"
    else claude plugin install "$id" 2>&1 | grep -v userConfig | tail -1 || echo "WARN: $id install failed; re-run install.sh"; fi
  done
fi
echo "done. Verify with: claude mcp list"
