#!/usr/bin/env python3
"""emaildb — persistent store for the email-ops system (stdlib only).

Holds metadata + classifications, never full bodies (view_url points at the source).
DB path: $EMAIL_OPS_DB or ~/.email-ops/email.db  (keep it OUT of git: it holds private data).

Commands
  init                         create/upgrade schema
  ingest FILE.json [--agent N] load an audit/triage JSON (schema: references/record-schema.md)
  search QUERY [--limit N]     full-text search over subject/summary/sender
  tasks [--all]                open tasks (or all)
  deadlines [--days N]         upcoming deadlines (default 60 days; includes overdue open ones)
  attention                    emails needing user action, by priority
  contacts [--limit N]         contacts by message volume
  subs [--rec R]               subscriptions (filter by recommendation)
  security                     open security flags
  rules [--status S]           organization rules
  rule-add TYPE PATTERN ACTION [--confirmed] [--notes T]
  rule-set ID STATUS           approve | reject | proposed
  task-set TASK_ID STATUS      open | waiting | done | cancelled   (user-confirmed only)
  correct EMAIL_ID FIELD VALUE record a user correction; locks the email from re-classification
  log ACTION TARGET REASON [--prev P] [--new N] [--auth A] [--result R]
  log-jsonl FILE [--auth A]    bulk-ingest a worker's JSONL action log
  audit [--limit N]            show audit trail
  report [--out FILE]          daily intelligence report (markdown)
  stats                        row counts per table
  snapshot OUT.gz / restore IN.gz [--force]   portable backup (Drive)
  sync-get KEY / sync-set KEY VALUE   incremental-sync cursor
"""
import argparse, json, os, signal, sqlite3, sys, datetime as dt
signal.signal(signal.SIGPIPE, signal.SIG_DFL)  # quiet when piped to head
from pathlib import Path

DB = Path(os.environ.get("EMAIL_OPS_DB", Path.home() / ".email-ops" / "email.db"))
NOW = lambda: dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")
TODAY = lambda: dt.date.today().isoformat()
PRIO = {1: "Critical", 2: "High", 3: "Medium", 4: "Low", 5: "Unnecessary"}

SCHEMA = """
CREATE TABLE IF NOT EXISTS emails(
  email_id TEXT PRIMARY KEY, thread_id TEXT, sender TEXT, sender_name TEXT, recipients TEXT,
  subject TEXT, received_date TEXT, sent_date TEXT, summary TEXT, view_url TEXT,
  category TEXT, subcategory TEXT, priority INTEGER, urgency TEXT, action_required INTEGER,
  action_status TEXT, deadline TEXT, attachments TEXT, related_contacts TEXT, related_projects TEXT,
  labels TEXT, proposed_labels TEXT, confidence REAL, reason TEXT, source_agent TEXT,
  user_locked INTEGER DEFAULT 0, last_processed TEXT);
CREATE INDEX IF NOT EXISTS ix_em_thread ON emails(thread_id);
CREATE INDEX IF NOT EXISTS ix_em_prio ON emails(priority, action_required);
CREATE VIRTUAL TABLE IF NOT EXISTS emails_fts USING fts5(email_id UNINDEXED, subject, summary, sender, sender_name);
CREATE TABLE IF NOT EXISTS contacts(
  contact_id INTEGER PRIMARY KEY, name TEXT, email_address TEXT UNIQUE, organization TEXT,
  relationship_category TEXT, communication_frequency TEXT, important_topics TEXT, last_contact TEXT,
  active_conversations TEXT, outstanding_commitments TEXT, notes TEXT, message_count INTEGER);
CREATE TABLE IF NOT EXISTS tasks(
  task_id TEXT PRIMARY KEY, description TEXT, source_email_id TEXT, thread_id TEXT, responsible TEXT,
  due_date TEXT, priority INTEGER, status TEXT, related_conversation TEXT, date_identified TEXT,
  last_updated TEXT, confidence REAL, user_confirmed INTEGER DEFAULT 0,
  UNIQUE(description, source_email_id));
CREATE TABLE IF NOT EXISTS conversations(
  thread_id TEXT PRIMARY KEY, participants TEXT, subject TEXT, conversation_summary TEXT,
  original_message_date TEXT, latest_message_date TEXT, current_status TEXT,
  unresolved_questions TEXT, outstanding_actions TEXT, related_tasks TEXT);
CREATE TABLE IF NOT EXISTS deadlines(
  id INTEGER PRIMARY KEY, date TEXT, description TEXT, source_email_id TEXT, certainty TEXT,
  task_id TEXT, UNIQUE(date, description));
CREATE TABLE IF NOT EXISTS subscriptions(
  sender TEXT PRIMARY KEY, name TEXT, type TEXT, est_frequency TEXT, count_seen INTEGER,
  last_received TEXT, relevance TEXT, recommendation TEXT, user_decision TEXT);
CREATE TABLE IF NOT EXISTS rules(
  id INTEGER PRIMARY KEY, rule_type TEXT, pattern TEXT, action TEXT, status TEXT DEFAULT 'proposed',
  confirmed INTEGER DEFAULT 0, created TEXT, notes TEXT, UNIQUE(rule_type, pattern, action));
CREATE TABLE IF NOT EXISTS security_flags(
  id INTEGER PRIMARY KEY, email_id TEXT, issue TEXT, severity TEXT, recommended_action TEXT,
  status TEXT DEFAULT 'open', UNIQUE(email_id, issue));
CREATE TABLE IF NOT EXISTS audit(
  id INTEGER PRIMARY KEY, ts TEXT, action TEXT, target TEXT, reason TEXT, previous_state TEXT,
  new_state TEXT, authorization TEXT, result TEXT);
CREATE TABLE IF NOT EXISTS sync_state(key TEXT PRIMARY KEY, value TEXT);
"""

def connect():
    DB.parent.mkdir(parents=True, exist_ok=True)
    c = sqlite3.connect(DB)
    c.row_factory = sqlite3.Row
    c.executescript(SCHEMA)
    return c

J = lambda v: json.dumps(v) if isinstance(v, (list, dict)) else v

def log(c, action, target, reason, prev=None, new=None, auth="auto", result="ok"):
    c.execute("INSERT INTO audit(ts,action,target,reason,previous_state,new_state,authorization,result)"
              " VALUES(?,?,?,?,?,?,?,?)", (NOW(), action, target, reason, J(prev), J(new), auth, result))

def next_task_id(c):
    n = c.execute("SELECT COUNT(*) FROM tasks").fetchone()[0]
    while True:
        n += 1
        tid = f"T-{n:04d}"
        if not c.execute("SELECT 1 FROM tasks WHERE task_id=?", (tid,)).fetchone():
            return tid

def upsert_email(c, e, agent):
    row = c.execute("SELECT user_locked, confidence FROM emails WHERE email_id=?", (e["email_id"],)).fetchone()
    if row and row["user_locked"]:
        return "locked"
    # Conflict resolution: keep the higher-confidence classification.
    if row and (row["confidence"] or 0) > (e.get("confidence") or 0):
        return "kept"
    f = dict(email_id=e["email_id"], thread_id=e.get("thread_id"), sender=e.get("sender"),
             sender_name=e.get("sender_name"), recipients=J(e.get("recipients")), subject=e.get("subject"),
             received_date=e.get("received_date"), sent_date=e.get("sent_date"), summary=e.get("summary"),
             view_url=e.get("view_url"), category=e.get("category"), subcategory=e.get("subcategory"),
             priority=e.get("priority"), urgency=e.get("urgency"), action_required=int(bool(e.get("action_required"))),
             action_status=e.get("action_status"), deadline=e.get("deadline"), attachments=J(e.get("attachments")),
             related_contacts=J(e.get("related_contacts")), related_projects=J(e.get("related_projects")),
             labels=J(e.get("labels")), proposed_labels=J(e.get("proposed_labels")), confidence=e.get("confidence"),
             reason=e.get("reason"), source_agent=agent, last_processed=NOW())
    c.execute(f"INSERT OR REPLACE INTO emails({','.join(f)}) VALUES({','.join('?'*len(f))})", list(f.values()))
    c.execute("DELETE FROM emails_fts WHERE email_id=?", (e["email_id"],))
    c.execute("INSERT INTO emails_fts VALUES(?,?,?,?,?)",
              (e["email_id"], e.get("subject"), e.get("summary"), e.get("sender"), e.get("sender_name")))
    return "updated" if row else "new"

def cmd_ingest(a):
    data = json.load(open(a.file))
    agent = a.agent or data.get("agent", Path(a.file).stem)
    c = connect(); stats = {}
    bump = lambda k: stats.__setitem__(k, stats.get(k, 0) + 1)
    for e in data.get("emails", []):
        if e.get("email_id"):
            bump("emails_" + upsert_email(c, e, agent))
    for t in data.get("tasks", []):
        ex = c.execute("SELECT task_id,user_confirmed FROM tasks WHERE description=? AND source_email_id IS ?",
                       (t["description"], t.get("source_email_id"))).fetchone()
        if ex:
            if not ex["user_confirmed"]:
                c.execute("UPDATE tasks SET due_date=?,priority=?,last_updated=? WHERE task_id=?",
                          (t.get("due_date"), t.get("priority"), NOW(), ex["task_id"]))
            bump("tasks_existing"); continue
        tid = next_task_id(c)
        c.execute("INSERT INTO tasks VALUES(?,?,?,?,?,?,?,?,?,?,?,?,0)",
                  (tid, t["description"], t.get("source_email_id"), t.get("thread_id"), t.get("responsible", "user"),
                   t.get("due_date"), t.get("priority", 3), t.get("status", "open"), t.get("thread_id"),
                   TODAY(), NOW(), t.get("confidence")))
        bump("tasks_new")
    for d in data.get("deadlines", []):
        if not d.get("source_email_id"):
            bump("deadlines_rejected_no_source"); continue   # every deadline must have a source
        cur = c.execute("INSERT OR IGNORE INTO deadlines(date,description,source_email_id,certainty) VALUES(?,?,?,?)",
                        (d["date"], d["description"], d["source_email_id"], d.get("certainty", "explicit")))
        bump("deadlines_new" if cur.rowcount else "deadlines_existing")
    for p in data.get("contacts", []):
        if not p.get("email_address"):
            continue
        addr = p["email_address"].lower()
        ex = c.execute("SELECT * FROM contacts WHERE email_address=?", (addr,)).fetchone()
        topics = sorted(set((json.loads(ex["important_topics"]) if ex and ex["important_topics"] else []) +
                            p.get("important_topics", [])))
        last = max(filter(None, [ex["last_contact"] if ex else None, p.get("last_contact")]), default=None)
        notes = "; ".join(filter(None, [ex["notes"] if ex else None, p.get("notes")]))
        c.execute("""INSERT INTO contacts(name,email_address,organization,relationship_category,important_topics,
                     last_contact,notes,message_count) VALUES(?,?,?,?,?,?,?,?)
                     ON CONFLICT(email_address) DO UPDATE SET name=coalesce(excluded.name,name),
                     organization=coalesce(excluded.organization,organization),
                     relationship_category=coalesce(excluded.relationship_category,relationship_category),
                     important_topics=excluded.important_topics,last_contact=excluded.last_contact,
                     notes=excluded.notes,message_count=max(coalesce(message_count,0),coalesce(excluded.message_count,0))""",
                  (p.get("name"), addr, p.get("organization"), p.get("relationship_category"), json.dumps(topics),
                   last, notes, p.get("message_count_est")))
        bump("contacts")
    for v in data.get("conversations", []):
        c.execute("""INSERT OR REPLACE INTO conversations(thread_id,participants,subject,conversation_summary,
                     original_message_date,latest_message_date,current_status,unresolved_questions,outstanding_actions)
                     VALUES(?,?,?,?,?,?,?,?,?)""",
                  (v["thread_id"], J(v.get("participants")), v.get("subject"), v.get("summary"),
                   v.get("original_message_date"), v.get("latest_message_date"), v.get("current_status"),
                   J(v.get("unresolved_questions")), J(v.get("outstanding_actions"))))
        bump("conversations")
    for s in data.get("subscriptions", []):
        ex = c.execute("SELECT user_decision, count_seen FROM subscriptions WHERE sender=?", (s["sender"],)).fetchone()
        c.execute("INSERT OR REPLACE INTO subscriptions VALUES(?,?,?,?,?,?,?,?,?)",
                  (s["sender"], s.get("name"), s.get("type"), s.get("est_frequency"),
                   max(s.get("count_seen") or 0, ex["count_seen"] or 0) if ex else s.get("count_seen"),
                   s.get("last_received"), s.get("relevance"), s.get("recommendation"),
                   ex["user_decision"] if ex else None))
        bump("subscriptions")
    for f in data.get("security_flags", []):
        cur = c.execute("INSERT OR IGNORE INTO security_flags(email_id,issue,severity,recommended_action) VALUES(?,?,?,?)",
                        (f.get("email_id"), f["issue"], f.get("severity"), f.get("recommended_action")))
        bump("security_new" if cur.rowcount else "security_existing")
    log(c, "ingest", a.file, f"audit/triage output from {agent}", new=stats)
    c.commit()
    print(json.dumps(stats))

def show(rows, cols):
    rows = list(rows)
    for r in rows:
        print(" | ".join("" if r[k] is None else str(r[k]) for k in cols))
    if not rows:
        print("(none)")

def cmd_search(a):
    c = connect()
    q = " ".join(a.query)
    try:
        rows = c.execute("""SELECT e.email_id,e.received_date,e.sender,e.subject,e.category,e.priority,e.view_url
                            FROM emails_fts f JOIN emails e USING(email_id) WHERE emails_fts MATCH ?
                            ORDER BY e.received_date DESC LIMIT ?""", (q, a.limit)).fetchall()
    except sqlite3.OperationalError:   # bad FTS syntax -> substring fallback
        like = f"%{q}%"
        rows = c.execute("""SELECT email_id,received_date,sender,subject,category,priority,view_url FROM emails
                            WHERE subject LIKE ? OR summary LIKE ? OR sender LIKE ? ORDER BY received_date DESC LIMIT ?""",
                         (like, like, like, a.limit)).fetchall()
    show(rows, ["received_date", "priority", "category", "sender", "subject", "view_url"])

def cmd_tasks(a):
    c = connect()
    where = "" if a.all else "WHERE status IN ('open','waiting','unknown')"
    show(c.execute(f"""SELECT t.*, e.view_url FROM tasks t LEFT JOIN emails e ON e.email_id=t.source_email_id {where}
                       ORDER BY coalesce(due_date,'9999'), priority"""),
         ["task_id", "due_date", "priority", "status", "responsible", "description", "view_url"])

def upcoming_deadlines(c, days):
    end = (dt.date.today() + dt.timedelta(days=days)).isoformat()
    return c.execute("""SELECT d.date,d.description,d.certainty,d.source_email_id,e.view_url FROM deadlines d
                        LEFT JOIN emails e ON e.email_id=d.source_email_id
                        WHERE d.date>=? AND d.date<=? ORDER BY d.date""",
                     ((dt.date.today() - dt.timedelta(days=7)).isoformat(), end)).fetchall()

def cmd_deadlines(a):
    show(upcoming_deadlines(connect(), a.days), ["date", "certainty", "description", "source_email_id", "view_url"])

def cmd_attention(a):
    show(connect().execute("""SELECT priority,action_status,deadline,sender,subject,view_url FROM emails
                              WHERE action_required=1 AND action_status!='completed' ORDER BY priority,
                              coalesce(deadline,'9999')"""),
         ["priority", "action_status", "deadline", "sender", "subject", "view_url"])

def cmd_contacts(a):
    show(connect().execute("SELECT * FROM contacts ORDER BY coalesce(message_count,0) DESC, last_contact DESC LIMIT ?",
                           (a.limit,)),
         ["name", "email_address", "organization", "relationship_category", "last_contact", "message_count"])

def cmd_subs(a):
    q, p = "SELECT * FROM subscriptions", ()
    if a.rec:
        q, p = q + " WHERE recommendation=?", (a.rec,)
    show(connect().execute(q + " ORDER BY count_seen DESC", p),
         ["count_seen", "sender", "name", "type", "est_frequency", "relevance", "recommendation", "user_decision"])

def cmd_security(a):
    show(connect().execute("""SELECT s.severity,s.issue,s.recommended_action,s.status,e.view_url FROM security_flags s
                              LEFT JOIN emails e USING(email_id) WHERE s.status='open'
                              ORDER BY CASE s.severity WHEN 'high' THEN 0 WHEN 'medium' THEN 1 ELSE 2 END"""),
         ["severity", "issue", "recommended_action", "view_url"])

def cmd_rules(a):
    q, p = "SELECT * FROM rules", ()
    if a.status:
        q, p = q + " WHERE status=?", (a.status,)
    show(connect().execute(q + " ORDER BY id", p), ["id", "status", "confirmed", "rule_type", "pattern", "action", "notes"])

def cmd_rule_add(a):
    c = connect()
    c.execute("INSERT OR IGNORE INTO rules(rule_type,pattern,action,status,confirmed,created,notes) VALUES(?,?,?,?,?,?,?)",
              (a.type, a.pattern, a.action, "approved" if a.confirmed else "proposed", int(a.confirmed), NOW(), a.notes))
    log(c, "rule_add", a.pattern, a.notes or "", new={"type": a.type, "action": a.action, "confirmed": a.confirmed},
        auth="user_approved" if a.confirmed else "auto")
    c.commit(); print("ok")

def cmd_rule_set(a):
    c = connect()
    prev = c.execute("SELECT status FROM rules WHERE id=?", (a.id,)).fetchone()
    if not prev:
        sys.exit(f"no rule {a.id}")
    c.execute("UPDATE rules SET status=?, confirmed=? WHERE id=?", (a.status, int(a.status == "approved"), a.id))
    log(c, "rule_set", f"rule:{a.id}", "user decision", prev=prev["status"], new=a.status, auth="user_approved")
    c.commit(); print("ok")

def cmd_task_set(a):
    c = connect()
    prev = c.execute("SELECT status FROM tasks WHERE task_id=?", (a.task_id,)).fetchone()
    if not prev:
        sys.exit(f"no task {a.task_id}")
    c.execute("UPDATE tasks SET status=?, last_updated=?, user_confirmed=1 WHERE task_id=?", (a.status, NOW(), a.task_id))
    log(c, "task_set", a.task_id, "user confirmed", prev=prev["status"], new=a.status, auth="user_approved")
    c.commit(); print("ok")

def cmd_correct(a):
    c = connect()
    allowed = {"category", "subcategory", "priority", "urgency", "action_required", "action_status", "deadline", "labels"}
    if a.field not in allowed:
        sys.exit(f"field must be one of {sorted(allowed)}")
    prev = c.execute(f"SELECT {a.field}, sender FROM emails WHERE email_id=?", (a.email_id,)).fetchone()
    if not prev:
        sys.exit("unknown email_id")
    c.execute(f"UPDATE emails SET {a.field}=?, user_locked=1, last_processed=? WHERE email_id=?", (a.value, NOW(), a.email_id))
    c.execute("INSERT OR IGNORE INTO rules(rule_type,pattern,action,status,confirmed,created,notes) VALUES(?,?,?,?,?,?,?)",
              ("correction", f"from:{prev['sender']}", f"{a.field}={a.value}", "proposed", 0, NOW(),
               "auto-proposed from a user correction; approve to generalise"))
    log(c, "correction", a.email_id, "user correction", prev=prev[a.field], new=a.value, auth="user_approved")
    c.commit(); print("ok")

def cmd_log(a):
    c = connect(); log(c, a.action, a.target, a.reason, a.prev, a.new, a.auth, a.result); c.commit(); print("ok")

def cmd_log_jsonl(a):
    """Ingest a worker's JSONL action log: {ts,action,target,rule,added,removed,result}."""
    c = connect(); n = 0
    for line in open(a.file):
        if not line.strip():
            continue
        r = json.loads(line)
        c.execute("INSERT INTO audit(ts,action,target,reason,previous_state,new_state,authorization,result)"
                  " VALUES(?,?,?,?,?,?,?,?)", (r.get("ts") or NOW(), r.get("action"), r.get("target"),
                  r.get("rule"), J(r.get("removed")), J(r.get("added")), a.auth, r.get("result", "ok")))
        n += 1
    c.commit(); print(f"logged {n}")

def cmd_audit(a):
    show(connect().execute("SELECT * FROM audit ORDER BY id DESC LIMIT ?", (a.limit,)),
         ["ts", "action", "target", "authorization", "result", "reason", "previous_state", "new_state"])

def cmd_stats(a):
    c = connect()
    for t in ["emails", "contacts", "tasks", "conversations", "deadlines", "subscriptions", "rules", "security_flags", "audit"]:
        print(f"{t}: {c.execute(f'SELECT COUNT(*) FROM {t}').fetchone()[0]}")

def cmd_report(a):
    c = connect(); out = []
    w = out.append
    w(f"# Email Intelligence Report — {TODAY()}\n")
    sec = c.execute("SELECT s.*, e.view_url FROM security_flags s LEFT JOIN emails e USING(email_id) "
                    "WHERE s.status='open' AND s.severity IN ('high','medium') ORDER BY s.severity").fetchall()
    if sec:
        w("## Security\n")
        for s in sec:
            w(f"- **{s['severity']}** — {s['issue']} → {s['recommended_action']}" + (f" ([source]({s['view_url']}))" if s['view_url'] else ""))
        w("")
    w("## Important messages\n")
    for r in c.execute("SELECT * FROM emails WHERE priority<=2 AND coalesce(action_status,'')!='completed' "
                       "ORDER BY priority, received_date DESC LIMIT 15"):
        w(f"- [{PRIO.get(r['priority'])}] **{r['subject']}** — {r['sender_name'] or r['sender']}: {r['summary'] or ''} ([open]({r['view_url']}))")
    w("\n## Requires your attention\n")
    for r in c.execute("SELECT * FROM emails WHERE action_required=1 AND action_status IN "
                       "('requires_response','requires_decision','requires_external_action','requires_followup') "
                       "ORDER BY priority, coalesce(deadline,'9999') LIMIT 20"):
        w(f"- {r['action_status'].replace('_', ' ')}: **{r['subject']}**" + (f" — due {r['deadline']}" if r['deadline'] else "") + f" ([open]({r['view_url']}))")
    w("\n## Upcoming deadlines\n")
    for d in upcoming_deadlines(c, 60):
        flag = " ⚠️ past" if d["date"] < TODAY() else ""
        w(f"- **{d['date']}**{flag} — {d['description']} ({d['certainty']})" + (f" ([source]({d['view_url']}))" if d['view_url'] else ""))
    w("\n## Conversations awaiting your reply\n")
    for v in c.execute("SELECT * FROM conversations WHERE current_status='awaiting_user' ORDER BY latest_message_date DESC"):
        w(f"- **{v['subject']}** (last {str(v['latest_message_date'])[:10]}) — {v['conversation_summary'] or ''}")
    w("\n## Waiting on others\n")
    for v in c.execute("SELECT * FROM conversations WHERE current_status='awaiting_other' ORDER BY latest_message_date DESC"):
        w(f"- **{v['subject']}** (last {str(v['latest_message_date'])[:10]})")
    w("\n## Open tasks\n")
    for t in c.execute("SELECT * FROM tasks WHERE status IN ('open','waiting') ORDER BY coalesce(due_date,'9999'), priority LIMIT 25"):
        w(f"- `{t['task_id']}` {t['description']}" + (f" — due {t['due_date']}" if t['due_date'] else "") + f" [{t['status']}]")
    n = lambda q: c.execute(q).fetchone()[0]
    w("\n## Inbox health (tracked records)\n")
    act = n("SELECT COUNT(*) FROM emails WHERE action_required=1 AND action_status!='completed'")
    unsub = n("SELECT COUNT(*) FROM subscriptions WHERE recommendation='unsubscribe_candidate'")
    secn = n("SELECT COUNT(*) FROM security_flags WHERE status='open'")
    w(f"- Recorded emails: {n('SELECT COUNT(*) FROM emails')} · needing action: {act}")
    w(f"- Subscriptions tracked: {n('SELECT COUNT(*) FROM subscriptions')} · unsubscribe candidates: {unsub}")
    w(f"- Open security flags: {secn}")
    text = "\n".join(out) + "\n"
    if a.out:
        Path(a.out).write_text(text); print(a.out)
    else:
        print(text)

def cmd_snapshot(a):
    """VACUUM + gzip the DB to a file (for upload to Drive)."""
    import gzip, shutil, tempfile
    c = connect(); c.commit()
    tmp = Path(tempfile.mkdtemp()) / "v.db"
    c.execute(f"VACUUM INTO '{tmp}'"); c.close()
    with open(tmp, "rb") as src, gzip.open(a.out, "wb", 9) as dst:
        shutil.copyfileobj(src, dst)
    print(a.out)

def cmd_restore(a):
    """Replace the local DB with a gzip snapshot; refuses to overwrite a newer local DB unless --force."""
    import gzip, shutil
    if DB.exists() and not a.force:
        sys.exit(f"{DB} exists; pass --force to replace it (a .bak copy is kept)")
    if DB.exists():
        shutil.copy2(DB, DB.with_suffix(".db.bak"))
    DB.parent.mkdir(parents=True, exist_ok=True)
    with gzip.open(a.file, "rb") as src, open(DB, "wb") as dst:
        shutil.copyfileobj(src, dst)
    c = connect(); log(c, "restore", a.file, "restored from snapshot"); c.commit(); cmd_stats(a)

def cmd_sync_get(a):
    r = connect().execute("SELECT value FROM sync_state WHERE key=?", (a.key,)).fetchone()
    print(r["value"] if r else "")

def cmd_sync_set(a):
    c = connect(); c.execute("INSERT OR REPLACE INTO sync_state VALUES(?,?)", (a.key, a.value)); c.commit(); print("ok")

def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    s = p.add_subparsers(dest="cmd", required=True)
    s.add_parser("init").set_defaults(f=lambda a: (connect(), print(f"ok {DB}")))
    x = s.add_parser("ingest"); x.add_argument("file"); x.add_argument("--agent"); x.set_defaults(f=cmd_ingest)
    x = s.add_parser("search"); x.add_argument("query", nargs="+"); x.add_argument("--limit", type=int, default=20); x.set_defaults(f=cmd_search)
    x = s.add_parser("tasks"); x.add_argument("--all", action="store_true"); x.set_defaults(f=cmd_tasks)
    x = s.add_parser("deadlines"); x.add_argument("--days", type=int, default=60); x.set_defaults(f=cmd_deadlines)
    s.add_parser("attention").set_defaults(f=cmd_attention)
    x = s.add_parser("contacts"); x.add_argument("--limit", type=int, default=30); x.set_defaults(f=cmd_contacts)
    x = s.add_parser("subs"); x.add_argument("--rec"); x.set_defaults(f=cmd_subs)
    s.add_parser("security").set_defaults(f=cmd_security)
    x = s.add_parser("rules"); x.add_argument("--status"); x.set_defaults(f=cmd_rules)
    x = s.add_parser("rule-add"); x.add_argument("type"); x.add_argument("pattern"); x.add_argument("action")
    x.add_argument("--confirmed", action="store_true"); x.add_argument("--notes"); x.set_defaults(f=cmd_rule_add)
    x = s.add_parser("rule-set"); x.add_argument("id", type=int); x.add_argument("status", choices=["approved", "rejected", "proposed"]); x.set_defaults(f=cmd_rule_set)
    x = s.add_parser("task-set"); x.add_argument("task_id"); x.add_argument("status", choices=["open", "waiting", "done", "cancelled"]); x.set_defaults(f=cmd_task_set)
    x = s.add_parser("correct"); x.add_argument("email_id"); x.add_argument("field"); x.add_argument("value"); x.set_defaults(f=cmd_correct)
    x = s.add_parser("log"); x.add_argument("action"); x.add_argument("target"); x.add_argument("reason")
    for o in ("prev", "new", "auth", "result"):
        x.add_argument(f"--{o}")
    x.set_defaults(f=cmd_log, auth="auto", result="ok")
    x = s.add_parser("log-jsonl"); x.add_argument("file"); x.add_argument("--auth", default="user_approved"); x.set_defaults(f=cmd_log_jsonl)
    x = s.add_parser("audit"); x.add_argument("--limit", type=int, default=30); x.set_defaults(f=cmd_audit)
    s.add_parser("stats").set_defaults(f=cmd_stats)
    x = s.add_parser("report"); x.add_argument("--out"); x.set_defaults(f=cmd_report)
    x = s.add_parser("snapshot"); x.add_argument("out"); x.set_defaults(f=cmd_snapshot)
    x = s.add_parser("restore"); x.add_argument("file"); x.add_argument("--force", action="store_true"); x.set_defaults(f=cmd_restore)
    x = s.add_parser("sync-get"); x.add_argument("key"); x.set_defaults(f=cmd_sync_get)
    x = s.add_parser("sync-set"); x.add_argument("key"); x.add_argument("value"); x.set_defaults(f=cmd_sync_set)
    a = p.parse_args(); a.f(a)

if __name__ == "__main__":
    main()
