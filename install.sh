#!/usr/bin/env bash
# Idempotent installer for this Claude Code environment.
# - Backs up ~/.claude/settings.json and ~/.claude/CLAUDE.md before changing them.
# - Merges settings.fragment.json (union of permission rules; never removes yours).
# - Links skills/ and agents/ into ~/.claude (symlinks, so `git pull` updates them).
# - Installs the vetted plugin set from the official marketplace, plus ponytail (third-party, MIT, pinned to v5.4.0 by commit).
# Usage: ./install.sh [--no-plugins] [--copy]   (--copy: copy instead of symlink)
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
C="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
PLUGINS=(superpowers serena playwright claude-md-management pyright-lsp session-report)
EXTRA=("ponytail@ponytail DietrichGebert/ponytail#4b36f09c2754e7663f93afe1ee8b79b684e59356")   # "plugin@marketplace owner/repo#commit" (v5.4.0)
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
        else: a.setdefault(k, v)
    return a
fr = json.load(open(frag))
merged = merge(cur, fr)
# Marketplace sources are ours to pin: the repo's entries replace any older ones (e.g. an unpinned ref).
for k, v in fr.get("extraKnownMarketplaces", {}).items():
    merged.setdefault("extraKnownMarketplaces", {})[k] = v
json.dump(merged, open(dst, "w"), indent=2)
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
  # Third-party marketplaces are pinned to a full commit id (tags can be moved); keep in sync with settings.fragment.json.
  for e in "${EXTRA[@]}"; do
    read -r id src <<<"$e"
    claude plugin marketplace add "$src" >/dev/null 2>&1 || true
    if claude plugin list 2>/dev/null | grep -q "$id"; then
      # Installed files from another commit (e.g. an older unpinned install): reinstall at the pin.
      # `plugin update` compares versions only, and a reinstall drops plugin options, so save and restore them.
      have=$(python3 -I -c 'import json,sys; d=json.load(open(sys.argv[1])); print(next((e.get("gitCommitSha") or "" for e in d["plugins"].get(sys.argv[2],[])), ""))' "$C/plugins/installed_plugins.json" "$id" 2>/dev/null || true)
      repo=${src%%#*}
      if [[ "$src" == *#* && -n "$have" && "$have" != "${src##*#}" ]] && ! git ls-remote --exit-code "https://github.com/$repo" HEAD >/dev/null 2>&1; then
        echo "WARN: can't reach $repo; $id stays at ${have:0:7} (re-run install.sh later)"
      elif [[ "$src" == *#* && -n "$have" && "$have" != "${src##*#}" ]]; then
        snap=$(mktemp); chmod 600 "$snap"
        python3 -I "$HERE/scripts/plugin-options.py" save "$C" "$id" "$snap"
        claude plugin uninstall "$id" --keep-data >/dev/null 2>&1 || true
        claude plugin install "$id" >/dev/null 2>&1 || echo "WARN: reinstall of $id failed; re-run install.sh (options saved and restored below)"
        python3 -I "$HERE/scripts/plugin-options.py" restore "$C" "$id" "$snap"; rm -f "$snap"
        echo "plugin $id: re-pinned ${have:0:7} -> $(cut -c1-7 <<<"${src##*#}") (options kept)"
      else echo "plugin $id: present"; fi
    else claude plugin install "$id" 2>&1 | tail -1 || echo "WARN: $id install failed; re-run install.sh"; fi
  done
fi
echo "done. Verify with: claude mcp list"
