#!/usr/bin/env bash
# Fixture tests for skills/owenview/scripts/drift.py (repo mode), plus the real registry.
# Usage: tests/test-owenview.sh   (exit 0 = all pass)
set -uo pipefail
HERE=$(cd "$(dirname "$0")/.." && pwd)
D="$HERE/skills/owenview/scripts/drift.py"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
fails=0
check() { # name expected_exit expected_grep
  out=$(python3 "$D" --root "$T" --today 2026-12-15 2>&1); rc=$?
  if [[ $rc == "$2" ]] && grep -q -- "$3" <<<"$out"; then echo "PASS $1"; else echo "FAIL $1 (exit $rc)"; sed 's/^/    /' <<<"$out"; fails=$((fails+1)); fi
}
reg() { mkdir -p "$T/owenview"; cat >"$T/owenview/registry.yaml"; }
mkdir -p "$T/skills/a" "$T/agents"; echo x >"$T/skills/a/SKILL.md"; echo x >"$T/agents/r.md"

reg <<'Y'
skills: [{id: skill.a, status: active, last_verified: 2026-12-01}]
agents: [{id: agent.r, status: active}]
Y
check "clean registry" 0 "0 drift, 0 warning"

mkdir -p "$T/skills/b"; echo x >"$T/skills/b/SKILL.md"
check "unregistered skill is drift" 1 "unregistered skill in repo: skills/b"
rm -r "$T/skills/b"

reg <<'Y'
skills: [{id: skill.a, status: active}, {id: skill.gone, status: active}, {id: skill.old, status: archived}, {id: skill.ext, status: active, external: true}]
agents: [{id: agent.r, status: active}]
Y
check "registered-but-missing skill is drift" 1 "missing from repo: skill.gone"
out=$(python3 "$D" --root "$T" --today 2026-12-15 2>&1)
if grep -qE "skill\.(old|ext)" <<<"$out"; then echo "FAIL archived/external skills must not drift"; fails=$((fails+1)); else echo "PASS archived/external skills ignored"; fi

reg <<'Y'
skills: [{id: skill.a, status: shiny}, {id: skill.a, status: active}]
agents: [{id: agent.r, status: active, last_verified: yesterday}]
Y
check "bad status is schema drift" 1 "status 'shiny'"
check "duplicate id is schema drift" 1 "duplicate id skill.a"
check "bad date is schema drift" 1 "last_verified 'yesterday'"

reg <<'Y'
skills: [{id: skill.a, status: active, last_verified: 2026-10-01}]
agents: [{id: agent.r, status: active}]
Y
check "stale entry warns but passes" 0 "stale: skill.a"

# --live with a fake `claude`: account-synced plugins are external (warn), unregistered ones drift.
mkdir -p "$T/bin" "$T/cfg/skills/a" "$T/cfg/agents"; echo x >"$T/cfg/skills/a/SKILL.md"; echo x >"$T/cfg/agents/r.md"
fake() { printf '#!/bin/sh\necho %q\n' "$1" >"$T/bin/claude"; chmod +x "$T/bin/claude"; }
live() { PATH="$T/bin:$PATH" CLAUDE_CONFIG_DIR="$T/cfg" python3 "$D" --root "$T" --today 2026-12-15 --live 2>&1; }
reg <<'Y'
skills: [{id: skill.a, status: active}]
agents: [{id: agent.r, status: active}]
plugins: []
Y
fake '[{"id":"vault-repair@synced","version":"unknown","scope":"synced","enabled":true}]'
out=$(live); rc=$?
if [[ $rc == 0 ]] && grep -q "account-synced plugin: vault-repair" <<<"$out"; then echo "PASS synced plugin warns, not drift"; else echo "FAIL synced plugin (exit $rc)"; sed 's/^/    /' <<<"$out"; fails=$((fails+1)); fi
fake '[{"id":"rogue@mkt","version":"1","scope":"user","enabled":true}]'
out=$(live); rc=$?
if [[ $rc == 1 ]] && grep -q "installed plugin not in registry: rogue" <<<"$out"; then echo "PASS unregistered user plugin drifts"; else echo "FAIL unregistered plugin (exit $rc)"; sed 's/^/    /' <<<"$out"; fails=$((fails+1)); fi

rm "$T/owenview/registry.yaml"
check "missing registry exits 2" 2 "no registry"

if python3 "$D" >/dev/null; then echo "PASS real registry has no drift"; else echo "FAIL real registry drift:"; python3 "$D" | sed 's/^/    /'; fails=$((fails+1)); fi
echo "$fails failure(s)"; exit $((fails>0))
