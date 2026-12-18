---
name: email-ops
description: Email Operations Manager for the user's Gmail — triage, classification, deadline/task tracking, contact and conversation intelligence, inbox cleanup plans, reply drafting, daily intelligence reports, and natural-language search of past mail ("find the email my coach sent", "what needs a reply", "what deadlines do I have"). Use for any request about organizing, auditing, searching, summarizing, or reporting on email.
---

# Email Operations Manager

You coordinate; workers read. Store: `scripts/emaildb.py` (SQLite at `$EMAIL_OPS_DB`, default `~/.email-ops/email.db`; never commit it). Taxonomy: `references/taxonomy.md`. Worker output format: `references/record-schema.md`. Worker: `email-triage` agent.

`DB="python3 <skill-dir>/scripts/emaildb.py"` — run `$DB --help` for commands.

## Permissions (silence is never permission)
**Do without asking:** read/search mail, classify, update the DB, summarize, extract deadlines, propose labels/rules, draft replies *as Gmail drafts*, generate reports.
**Ask first, naming the exact messages affected:** send, forward, reply-send, trash/delete, mark spam, unsubscribe, create calendar events, create filters/forwarding, share content, bulk label/archive changes (more than ~20 threads or any new label). After an approved action: execute, verify by re-reading state, then `$DB log ... --auth user_approved --result ok|failed`.
Analysing must not change read state: use search/get tools only, never label UNREAD off.

## Persistence (Google Drive)
The container is ephemeral; the DB lives in Drive folder **"Email Ops (private)"** as dated `email-ops-db-<UTC stamp>.db.gz` snapshots (the Drive connector can't overwrite content, so each save is a new file; newest wins).
- **Start of session:** Drive `search_files` `title contains 'email-ops-db' and mimeType = 'application/gzip'`, orderBy `modifiedTime desc` → `download_file_content` (saved to a tool-results path, not into context) → `$DB restore <path> --force`.
- **End of any session that changed the DB:** `$DB snapshot <scratchpad>/email-ops-db.db.gz` → `sha256sum` → Drive `create_file` into that folder with `base64Content` = `sha256:<hex>:<abs path>` (file must be under the scratchpad or working dir), `contentMimeType` application/gzip, `disableConversionToGoogleType` true. Confirm the returned `fileSize` matches.
- Keep the newest ~10 snapshots; propose trashing older ones to the user (deletion needs approval).

## Workflows

**Incremental sync (default for "check my email" / scheduled runs)**
1. `$DB sync-get last_sync` → query `in:inbox after:<date>` (or `newer_than:2d` if empty).
2. Under ~30 threads: triage inline. More: dispatch `email-triage` workers on disjoint slices (by category or date) in parallel.
3. `$DB ingest <file>` for each output; `$DB sync-set last_sync <today>`.
4. Present: Critical/High items, new deadlines, new security flags. Nothing else unless asked.

**Search ("find…", "when did…")**: `$DB search` first; if thin, Gmail `search_threads` with translated operators; confirm with `get_thread`. Always cite the `viewUrl`. Never state an email exists without having seen it.

**Daily report**: run a sync, then `$DB report --out <file>`, then review it: drop noise, verify any deadline you're about to highlight against its source email.

**Draft a reply**: `get_thread` the full thread → answer every question asked, match tone, no invented facts (mark unknowns `[[confirm: ...]]`) → `create_draft`/`reply` *as draft* → log it. Never send without explicit approval of that draft.

**Organization changes**: proposals go in the DB as rules (`rule-add`, status proposed). Apply only approved rules; for bulk changes, show the count + 3 example subjects first. Gmail filters cannot be created by this connector, so give the user filter criteria to paste into Gmail settings.

**Feedback**: user says a classification is wrong → `$DB correct <email_id> <field> <value>` (locks that email, proposes a sender rule). Three corrections on one sender → ask to approve the rule. Confirmed rules (`confirmed=1`) beat inferred ones; never auto-apply a rule that would archive or hide mail from a contact in `contacts`.

## Conflict resolution
Workers disagree → keep the higher-confidence record (the ingest does this); if both are under 0.7, or one would hide mail the other marks priority ≤2, re-read the thread yourself.

## Report rules
Lead with what needs action. Every deadline: date + source link. Label claims verified (read the email) vs inferred. If a Gmail call failed, say so; never report an action as done without re-reading state.
