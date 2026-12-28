#!/usr/bin/env python3
"""Watch local Claude Code agents from their transcripts. Costs no tokens itself, except one short note per warning.

agent-usage.py            print today's agents as JSON
agent-usage.py publish    (hook) write that JSON where the Scriptable widget reads it, via iCloud Drive
agent-usage.py guard      (hook) tell an agent once each time its context passes another WARN tokens
"""
import datetime, glob, hashlib, json, os, sys, tempfile, time

ROOT = os.path.join(os.environ.get("CLAUDE_CONFIG_DIR") or os.path.expanduser("~/.claude"), "projects")
ICLOUD = os.path.expanduser("~/Library/Mobile Documents/iCloud~dk~simonbs~Scriptable/Documents")
OUT = os.path.join(ICLOUD, "claude-agents.json")
WARN = int(os.environ.get("AGENT_USAGE_WARN") or 200_000)
EVERY = 45  # seconds between publishes


def context(u):
    return sum(u.get(k) or 0 for k in ("input_tokens", "cache_read_input_tokens", "cache_creation_input_tokens"))


def cost(u):
    """Tokens weighted by their price relative to one input token."""
    # shortcut: every model counts the same, add per-model weights if you mix Opus with Haiku a lot
    made = u.get("cache_creation_input_tokens") or 0
    hour = (u.get("cache_creation") or {}).get("ephemeral_1h_input_tokens") or 0
    return ((u.get("input_tokens") or 0) + 0.1 * (u.get("cache_read_input_tokens") or 0)
            + 1.25 * (made - hour) + 2 * hour + 5 * (u.get("output_tokens") or 0))


def entries(lines):
    for line in lines:
        # Skip bulky lines cheaply; quotes inside tool output are escaped, so these match only real keys.
        if b'"type":"assistant"' in line or b'"type":"user"' in line or b'-title"' in line:
            try:
                e = json.loads(line)
            except ValueError:  # a line still being written
                continue
            if isinstance(e, dict):
                yield e


def doing(block):
    i = block.get("input") or {}
    if i.get("description"):
        return str(i["description"])
    path = i.get("file_path") or i.get("path")
    name = str(block.get("name", "")).split("__")[-1].replace("_", " ")
    return f"{name} {os.path.basename(str(path))}" if path else name


def read_agent(path, midnight):
    """One session: its main transcript plus its subagents'."""
    usage, title, cwd, step, ctx, busy, at = {}, {}, "", "", 0, False, 0
    for f in [path, *glob.glob(os.path.join(glob.escape(path[:-6]), "**", "*.jsonl"), recursive=True)]:
        if os.path.getmtime(f) < midnight:
            continue
        with open(f, "rb") as fh:
            for e in entries(fh):
                kind, m = e.get("type"), e.get("message") or {}
                if str(kind).endswith("-title"):
                    title[kind] = e.get("customTitle") or e.get("aiTitle")
                    continue
                try:
                    t = datetime.datetime.fromisoformat(e["timestamp"].replace("Z", "+00:00")).timestamp()
                except (KeyError, ValueError):
                    continue
                at = max(at, t)
                u = m.get("usage")
                # One response is logged once per content block; key by id so it counts once.
                if kind == "assistant" and u and t >= midnight:
                    usage[m.get("id")] = u
                if f != path or e.get("isSidechain"):
                    continue
                cwd = cwd or e.get("cwd") or ""
                if kind == "user":
                    busy = True
                elif u and m.get("model") != "<synthetic>":
                    ctx, busy = context(u), m.get("stop_reason") not in ("end_turn", "stop_sequence")
                    tools = [b for b in m.get("content") or [] if b.get("type") == "tool_use"]
                    step = doing(tools[-1]) if tools else step
    if not usage:
        return None
    project = os.path.basename(cwd.split("/.claude/worktrees/")[0])
    name = title.get("custom-title") or title.get("ai-title") or project or "Agent"
    return {"id": os.path.basename(path)[:-6], "title": name[:60], "project": project[:40], "doing": step[:80],
            "busy": busy, "at": int(at * 1000), "context": ctx,
            "tokens": sum(context(u) + (u.get("output_tokens") or 0) for u in usage.values()),
            "cost": sum(map(cost, usage.values()))}


def snapshot(stopped=None):
    midnight = datetime.datetime.now().replace(hour=0, minute=0, second=0, microsecond=0).timestamp()
    agents = []
    for p in glob.glob(os.path.join(glob.escape(ROOT), "*", "*.jsonl")):
        try:
            a = read_agent(p, midnight)
        except OSError:  # deleted while we read
            continue
        if a:
            a["busy"] = a["busy"] and a["id"] != stopped  # the transcript can lag behind the Stop hook
            agents.append(a)
    total = sum(a["cost"] for a in agents) or 1
    for a in agents:
        a["share"] = round(a.pop("cost") / total, 3)
    agents.sort(key=lambda a: (not a["busy"], -a["at"]))
    return {"at": int(time.time() * 1000), "warn": WARN, "tokens": sum(a["tokens"] for a in agents),
            "count": len(agents), "agents": agents[:12]}


def publish(hook):
    if not os.path.isdir(ICLOUD):  # no Scriptable here: a cloud session, or not set up yet
        return
    stopped = hook.get("session_id") if hook.get("hook_event_name") == "Stop" else None
    if not stopped and os.path.exists(OUT) and time.time() - os.path.getmtime(OUT) < EVERY:
        return
    fd, tmp = tempfile.mkstemp(dir=ICLOUD, prefix=".claude-agents", suffix=".tmp")
    try:
        with os.fdopen(fd, "w") as f:
            json.dump(snapshot(stopped), f)
        os.replace(tmp, OUT)
    except BaseException:
        os.unlink(tmp)
        raise


def guard(hook):
    path = hook.get("transcript_path") or ""
    if hook.get("agent_id") or not os.path.isfile(path):  # subagents share the parent's transcript path
        return
    with open(path, "rb") as f:
        f.seek(max(0, os.path.getsize(path) - 2_000_000))
        seen = {e["message"].get("id"): context(e["message"]["usage"]) for e in entries(f)
                if e.get("type") == "assistant" and not e.get("isSidechain") and (e.get("message") or {}).get("usage")
                and e["message"].get("model") != "<synthetic>"}
    if len(seen) < 2:
        return
    (_, before), (msg, now) = list(seen.items())[-2:]
    if now // WARN <= before // WARN:
        return
    # Parallel tool calls each run this hook; only the first one to create the marker speaks.
    mark = os.path.join(tempfile.gettempdir(), "agent-usage-" + hashlib.sha256(f"{path}{msg}".encode()).hexdigest()[:16])
    try:
        open(mark, "x").close()
    except FileExistsError:
        return
    print(json.dumps({"hookSpecificOutput": {"hookEventName": hook.get("hook_event_name"), "additionalContext":
        f"Usage check: this session's context is {now // 1000}K tokens, and every further call re-reads all of it. "
        "Stay on what the user asked, start no side work, trim tool output and read ranges, not whole files. "
        "When the current task is done, suggest /compact or a new session."}}))


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else ""
    if mode in ("publish", "guard"):
        {"publish": publish, "guard": guard}[mode](json.load(sys.stdin))
    else:
        print(json.dumps(snapshot(), indent=1))
