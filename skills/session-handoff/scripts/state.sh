#!/usr/bin/env bash
# Bounded git state snapshot for a handoff. Read-only.
# Usage: state.sh [repo-path]
set -uo pipefail
cd "${1:-.}" || exit 1
git rev-parse --git-dir >/dev/null 2>&1 || { echo "not a git repo: $PWD"; exit 1; }
b=$(git branch --show-current); up=$(git rev-parse --abbrev-ref '@{u}' 2>/dev/null)
echo "repo: $(basename "$(git rev-parse --show-toplevel)")  branch: ${b:-DETACHED at $(git rev-parse --short HEAD)}"
if [[ -n $up ]]; then
  read -r behind ahead < <(git rev-list --left-right --count "$up...HEAD")
  echo "upstream: $up  ahead: $ahead  behind: $behind  (as of last fetch)"
  ((ahead)) && { echo "UNPUSHED commits:"; git log --oneline "$up..HEAD" | head -20 | sed 's/^/  /'; }
else
  echo "upstream: NONE — nothing on this branch is pushed"
fi
d=$(git status --porcelain=v1)
if [[ -n $d ]]; then echo "UNCOMMITTED ($(wc -l <<<"$d") paths):"; head -25 <<<"$d" | sed 's/^/  /'; else echo "working tree: clean"; fi
s=$(git stash list | wc -l); ((s)) && echo "STASHES: $s (not pushed; commit or mention them)"
echo "recent commits:"; git log --oneline -5 2>/dev/null | sed 's/^/  /' | grep . || echo "  (none yet)"
[[ -f HANDOFF.md ]] && echo "HANDOFF.md present ($(git log -1 --format=%cr -- HANDOFF.md 2>/dev/null || echo uncommitted))"
exit 0
