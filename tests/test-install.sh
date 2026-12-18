#!/usr/bin/env bash
# Runs install.sh --no-plugins against a throwaway config dir and checks its promises.
# Usage: tests/test-install.sh   (exit 0 = all pass)
set -uo pipefail
HERE=$(cd "$(dirname "$0")/.." && pwd)
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export CLAUDE_CONFIG_DIR="$T/c" HOME="$T/home"
mkdir -p "$CLAUDE_CONFIG_DIR/skills/github-ops" "$HOME"
fails=0
ok() { if eval "$2"; then echo "PASS $1"; else echo "FAIL $1"; fails=$((fails+1)); fi; }

# Pre-existing user state the installer must respect.
cat >"$CLAUDE_CONFIG_DIR/settings.json" <<'J'
{"model":"mine","permissions":{"ask":["Bash(rm:*)","Bash(git push --force:*)"]}}
J
echo "my own rules" >"$CLAUDE_CONFIG_DIR/CLAUDE.md"
echo "user's own skill" >"$CLAUDE_CONFIG_DIR/skills/github-ops/SKILL.md"

run() { bash "$HERE/install.sh" --no-plugins --no-external "$@" >"$T/out" 2>&1; }   # skill packs: network test below
ok "first run exits 0" 'run'
S="$CLAUDE_CONFIG_DIR/settings.json"
ok "user scalar kept" '[[ $(jq -r .model "$S") == mine ]]'
ok "user ask rule kept" 'jq -e ".permissions.ask | index(\"Bash(rm:*)\")" "$S" >/dev/null'
ok "fragment deny merged" 'jq -e ".permissions.deny | index(\"Read(**/.env)\")" "$S" >/dev/null'
ok "marketplaces merged" 'jq -e ".extraKnownMarketplaces.ponytail" "$S" >/dev/null'
ok "settings backed up" 'ls "$CLAUDE_CONFIG_DIR"/backups/settings.json.* >/dev/null 2>&1'
ok "CLAUDE.md backed up" 'ls "$CLAUDE_CONFIG_DIR"/backups/CLAUDE.md.* >/dev/null 2>&1'
ok "user CLAUDE.md untouched" '[[ $(cat "$CLAUDE_CONFIG_DIR/CLAUDE.md") == "my own rules" ]]'
ok "user's same-named skill not replaced" '[[ ! -L "$CLAUDE_CONFIG_DIR/skills/github-ops" ]] && grep -q "user.s own" "$CLAUDE_CONFIG_DIR/skills/github-ops/SKILL.md"'
ok "repo skill symlinked" '[[ -L "$CLAUDE_CONFIG_DIR/skills/repo-orient" ]]'
ok "agent symlinked" '[[ -L "$CLAUDE_CONFIG_DIR/agents/researcher.md" ]]'

# shellcheck disable=SC2034  # read inside the eval'd check below
before=$(jq -c . "$S")
ok "second run exits 0" 'run'
ok "idempotent: settings unchanged on re-run" '[[ $(jq -c . "$S") == "$before" ]]'
ok "no duplicate rules" '[[ $(jq "[.permissions[][]] | length" "$S") == $(jq "[.permissions[][]] | unique | length" "$S") ]]'

# --copy mode, and re-running it must refresh the copies it made.
rm -rf "$CLAUDE_CONFIG_DIR"; mkdir -p "$CLAUDE_CONFIG_DIR"
ok "copy mode exits 0" 'run --copy'
ok "copy mode makes real dirs" '[[ -d "$CLAUDE_CONFIG_DIR/skills/repo-orient" && ! -L "$CLAUDE_CONFIG_DIR/skills/repo-orient" ]]'
ok "fresh install gets CLAUDE.md" 'cmp -s "$HERE/CLAUDE.md" "$CLAUDE_CONFIG_DIR/CLAUDE.md"'
echo stale >"$CLAUDE_CONFIG_DIR/skills/repo-orient/SKILL.md"
ok "copy re-run exits 0" 'run --copy'
ok "copy re-run refreshes its own copies" 'cmp -s "$HERE/skills/repo-orient/SKILL.md" "$CLAUDE_CONFIG_DIR/skills/repo-orient/SKILL.md"'
ok "copy re-run backs up the replaced copy" 'grep -qx stale "$CLAUDE_CONFIG_DIR"/backups/repo-orient.*/SKILL.md'
echo '{"extraKnownMarketplaces":{"ponytail":{"source":{"source":"github","repo":"DietrichGebert/ponytail","ref":"oldsha"}}}}' >"$CLAUDE_CONFIG_DIR/settings.json"
ok "re-run with old pin exits 0" 'run --copy'
ok "fragment pin overrides user's old ref" '[[ $(jq -r .extraKnownMarketplaces.ponytail.source.ref "$CLAUDE_CONFIG_DIR/settings.json") == $(jq -r .extraKnownMarketplaces.ponytail.source.ref "$HERE/settings.fragment.json") ]]'

# Pinned skill packs need the network; opt in with TEST_NETWORK=1.
if [[ ${TEST_NETWORK:-0} == 1 ]]; then
  ok "skill packs install" 'bash "$HERE/install.sh" --no-plugins >"$T/net" 2>&1 || { tail -5 "$T/net"; false; }'
  ok "taste skill at its pin" '[[ -f "$CLAUDE_CONFIG_DIR/skills/design-taste-frontend/SKILL.md" ]] && [[ $(git -C "$CLAUDE_CONFIG_DIR/external/taste-skill" rev-parse HEAD) == $(grep -o "taste-skill [0-9a-f]\{40\}" "$HERE/install.sh" | cut -d" " -f2) ]]'
  ok "every blender pack skill installed" 'B="$CLAUDE_CONFIG_DIR/external/cc-blender-skill/plugin/skills"; [[ $(ls -d "$B"/*/ | wc -l) == 30 ]] && ( for d in "$B"/*/; do [[ -f "$CLAUDE_CONFIG_DIR/skills/$(basename "$d")/SKILL.md" ]] || exit 1; done )'
fi

echo "{bad" >"$S"
ok "bad settings.json fails loudly, keeps backup" '! run && ls "$CLAUDE_CONFIG_DIR"/backups/settings.json.* >/dev/null 2>&1'

((fails)) && { echo "--- last installer output ---"; cat "$T/out"; }
echo "$fails failure(s)"; exit $((fails>0))
