#!/usr/bin/env bash
# Idempotent installer for this Claude Code environment.
# - Backs up ~/.claude/settings.json and ~/.claude/CLAUDE.md before changing them.
# - Merges settings.fragment.json (union of permission rules; never removes yours).
# - Links skills/ and agents/ into ~/.claude (symlinks, so `git pull` updates them).
# - Installs the vetted plugin set from the official marketplace.
# - Fetches vetted third-party skill packs pinned to reviewed commits (EXTERNAL below).
# Usage: ./install.sh [--no-plugins] [--no-external] [--copy]   (--copy: copy instead of symlink)
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
C="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
PLUGINS=(superpowers serena playwright claude-md-management pyright-lsp session-report)
MODE=link; DO_PLUGINS=1; DO_EXTERNAL=1
for a in "$@"; do case $a in --no-plugins) DO_PLUGINS=0;; --no-external) DO_EXTERNAL=0;; --copy) MODE=copy;; esac; done
# Third-party skill packs: "repo-url  reviewed-commit  path-in-repo  [install-name]".
# No install-name: every child folder of the path is one skill (kept side by side; they link to siblings).
# Bump a commit only after re-reviewing the diff (see skills/tool-evaluation).
EXTERNAL=(
  "https://github.com/Leonxlnx/taste-skill 952435f63acece7d2fcb4b4d3c1786c1c43603e0 skills/taste-skill design-taste-frontend"
  "https://github.com/RobLe3/cc-blender-skill a2634b588e80265e796aa53f8ab178d75105c2af plugin/skills"
)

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
        else: a.setdefault(k, v)
    return a
json.dump(merge(cur, json.load(open(frag))), open(dst, "w"), indent=2)
print("settings merged ->", dst)
PY

# CLAUDE.md: install if absent; if present and different, leave it and report.
if [[ ! -f "$C/CLAUDE.md" ]]; then cp "$HERE/CLAUDE.md" "$C/CLAUDE.md"; echo "installed CLAUDE.md"
elif ! cmp -s "$HERE/CLAUDE.md" "$C/CLAUDE.md"; then echo "NOTE: $C/CLAUDE.md exists and differs; kept yours (diff it against $HERE/CLAUDE.md)"; fi

place() { # src dst
  if [[ -e "$2" && ! -L "$2" ]]; then echo "skip $2 (exists, not ours)"; return; fi
  rm -f "$2"; if [[ $MODE == link ]]; then ln -s "$1" "$2"; else cp -r "$1" "$2"; fi
}
for s in "$HERE"/skills/*/; do place "${s%/}" "$C/skills/$(basename "$s")"; done
for a in "$HERE"/agents/*.md; do place "$a" "$C/agents/$(basename "$a")"; done
echo "skills: $(ls "$HERE/skills" | tr '\n' ' ')  agents: $(ls "$HERE/agents" | tr '\n' ' ')"

if ((DO_EXTERNAL)); then
  for e in "${EXTERNAL[@]}"; do
    read -r url sha sub name <<<"$e"
    cache="$C/external/$(basename "$url")"
    [[ -d $cache/.git ]] || git clone -q --filter=blob:none "$url" "$cache"
    git -C "$cache" cat-file -e "$sha^{commit}" 2>/dev/null || git -C "$cache" fetch -q origin
    git -C "$cache" -c advice.detachedHead=false checkout -q "$sha"
    if [[ -n ${name:-} ]]; then place "$cache/$sub" "$C/skills/$name"
    else for s in "$cache/$sub"/*/; do place "${s%/}" "$C/skills/$(basename "$s")"; done; fi
    echo "external: $(basename "$url")@${sha:0:7} ($sub${name:+ -> $name})"
  done
fi

if ((DO_PLUGINS)) && command -v claude >/dev/null; then
  claude plugin marketplace add anthropics/claude-plugins-official >/dev/null 2>&1 || true
  for p in "${PLUGINS[@]}"; do
    if claude plugin list 2>/dev/null | grep -q "$p@claude-plugins-official"; then echo "plugin $p: present"
    else claude plugin install "$p@claude-plugins-official" 2>&1 | tail -1; fi
  done
fi
echo "done. Verify with: claude mcp list"
