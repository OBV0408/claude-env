#!/usr/bin/env bash
# Measure real per-turn input tokens of a trivial headless prompt, and which skills/tools it fired.
# Usage: turn-cost.sh [extra claude flags...]
#   e.g. turn-cost.sh                                   # current setup
#        turn-cost.sh --strict-mcp-config --mcp-config '{"mcpServers":{}}'   # without MCP servers
# To price one plugin: `claude plugin disable X`, run this, then `claude plugin enable X`.
# Costs one small Sonnet call per run.
PROMPT=${TURN_COST_PROMPT:-"What does HTTP status 409 mean? One sentence."}
timeout 240 claude -p "$PROMPT" --model sonnet --max-turns 1 --output-format stream-json --verbose "$@" 2>/dev/null |
python3 -I -c '
import sys, json
fired = []; tok = None
for line in sys.stdin:
    try: e = json.loads(line)
    except ValueError: continue
    if e.get("type") == "assistant":
        for c in e["message"].get("content", []):
            if c.get("type") == "tool_use":
                fired.append(c["input"].get("skill") if c["name"] == "Skill" else c["name"])
    if e.get("type") == "result":
        u = e.get("usage", {})
        tok = sum(u.get(k, 0) for k in ("input_tokens", "cache_read_input_tokens", "cache_creation_input_tokens"))
print(f"input_tokens={tok} fired={fired or None}")'
