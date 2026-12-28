#!/usr/bin/env bash
# Runs scripts/agent-usage.py on made-up transcripts. Usage: tests/test-agent-usage.sh   (exit 0 = all pass)
set -uo pipefail
HERE=$(cd "$(dirname "$0")/.." && pwd)
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export HOME="$T" CLAUDE_CONFIG_DIR="$T/c" TMPDIR="$T/tmp" TZ=UTC
P="$CLAUDE_CONFIG_DIR/projects/-x-app"; mkdir -p "$P/s1/subagents" "$TMPDIR"
fails=0
ok() { if eval "$2"; then echo "PASS $1"; else echo "FAIL $1"; fails=$((fails+1)); fi; }
# shellcheck disable=SC2120  # called with arguments inside the eval'd checks below
run() { python3 -I "$HERE/scripts/agent-usage.py" "$@"; }
now=$(date -u +%FT%TZ); old=2020-01-01T00:00:00Z
say() { # id time input cache_read output stop [tool json]
  echo "{\"type\":\"assistant\",\"timestamp\":\"$2\",\"cwd\":\"/x/app\",\"message\":{\"id\":\"$1\",\"stop_reason\":\"$6\",\"content\":[${7:-}],\"usage\":{\"input_tokens\":$3,\"cache_read_input_tokens\":$4,\"output_tokens\":$5}}}"; }
edit='{"type":"tool_use","name":"Edit","input":{"file_path":"/x/app/main.py"}}'

{ echo '{"type":"ai-title","aiTitle":"Fix login"}'
  say m0 $old 999 0 0 end_turn
  say m1 "$now" 100 1000 10 tool_use; say m1 "$now" 100 1000 10 tool_use "$edit"
  echo '{"type":"assistant","trunc'; } >"$P/s1.jsonl"
say a1 "$now" 50 0 0 end_turn >"$P/s1/subagents/agent-1.jsonl"
say b1 "$now" 350 0 0 end_turn >"$P/s2.jsonl"
S="$T/s.json"; run >"$S"
q() { [[ $(jq -r "$1" "$S") == "$2" ]]; }
ok "counts each response once, today only, with subagents" 'q ".agents[0].tokens" 1160'
ok "title, step, context, busy" 'q ".agents[0]|[.title,.doing,.context,.busy]|join(\"|\")" "Fix login|Edit main.py|1100|true"'
ok "share is price-weighted" 'q ".agents[0].share" 0.462'
ok "finished agent falls back to project name" 'q ".agents[1]|[.title,.busy]|join(\"|\")" "app|false"'

hook() { echo "{\"hook_event_name\":\"$1\",\"session_id\":\"s1\",\"transcript_path\":\"$P/s1.jsonl\"${2:-}}"; }
ok "publish does nothing without Scriptable" 'hook Stop | run publish && [[ ! -e "$T/Library" ]]'
D="$T/Library/Mobile Documents/iCloud~dk~simonbs~Scriptable/Documents"; mkdir -p "$D"
ok "Stop publishes the session as finished" 'hook Stop | run publish && [[ $(jq "[.agents[]|select(.busy)]|length" "$D/claude-agents.json") == 0 ]]'
ok "publish is throttled between stops" 'echo x >"$D/claude-agents.json"; hook PostToolUse | run publish; [[ $(cat "$D/claude-agents.json") == x ]]'
ok "no temp files left" '[[ $(ls -A "$D") == claude-agents.json ]]'

export AGENT_USAGE_WARN=1000
ok "guard silent below the next step" '[[ -z $(AGENT_USAGE_WARN=5000; export AGENT_USAGE_WARN; hook PostToolUse | run guard) ]]'
ok "guard silent for subagents" '[[ -z $(hook PostToolUse ",\"agent_id\":\"a\"" | run guard) ]]'
ok "guard warns on crossing" 'hook PostToolUse | run guard | jq -e ".hookSpecificOutput|.hookEventName==\"PostToolUse\" and (.additionalContext|test(\"1K tokens\"))" >/dev/null'
ok "guard warns only once per crossing" '[[ -z $(hook PostToolUse | run guard) ]]'

echo "$fails failure(s)"; exit $((fails>0))
