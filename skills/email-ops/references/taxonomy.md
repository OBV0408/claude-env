# Classification taxonomy (shared by every email-ops worker)

## Priority (importance) — 1..5
| # | Level | Use when | Examples |
|---|---|---|---|
| 1 | Critical | Consequence if missed in ~48h, or account security at risk | admissions decision/portal action due, unrecognised login, payment failing |
| 2 | High | Matters to the user's real responsibilities; act within days | coach personally writing back, FAFSA/CSS item, application checklist gap |
| 3 | Medium | Relevant, not pressing | school/team logistics, receipts you may need, terms changes on accounts you use |
| 4 | Low | Informational, read when convenient | newsletters you value, order shipped |
| 5 | Unnecessary | Promotions, redundant notifications, mass marketing from schools not applied to | retail sales, "apply to X!" from non-applied colleges |

Urgency is separate: `immediate` (<48h), `soon` (<2 weeks), `later`, `none`. A Critical-importance item can be `later`; a Low item can be `immediate` (a sale ending tonight is still priority 5).

## Action status
requires_response · requires_decision · requires_external_action (do something outside email: upload, pay, register) · waiting_on_other · informational · completed · requires_followup.
Opening/reading an email never makes it `completed`. Only thread evidence (user replied, confirmation received) or the user saying so does.

## Categories → Gmail labels (nested with `/`)
Keep it to the labels below; add a new one only when 5+ messages need it and no existing label fits.

- `@Action` — needs the user (any category). `@Waiting` — the user is waiting on someone.
- `Education/Applications` — colleges the user APPLIED to: portals, checklists, decisions, interviews.
- `Education/Financial Aid` — FAFSA, CSS Profile, aid offers, scholarships (existing `FAFSA` label nests here).
- `Education/School` — high school, teachers, counselor, College Board/AP/SAT/ACT.
- `Education/College Marketing` — mass admissions marketing from schools NOT applied to (archive-able).
- `Baseball/Recruiting` — personally written coach mail, showcase results, recruiting profiles.
- `Baseball/Camps & Showcases` — bulk camp/showcase marketing.
- `Personal` — family, friends, personal conversations.
- `Finance/Receipts` · `Finance/Bills & Subscriptions` · `Finance/Banking`
- `Accounts/Security` — login alerts, OAuth grants, password/2FA changes.
- `Accounts/Notifications` — routine service notices, ToS updates.
- `Reading/News` — newsletters the user keeps.
- Promotions stay in Gmail's Promotions tab — no custom label needed (use the native category).

## Confidence
0.9+: explicit evidence (portal email naming applicant ID, user's own reply). 0.6–0.9: strong inference. <0.6: guess — say so in `reason`; the manager must not act on it without review.

## Security heuristics
Flag: sender domain ≠ brand domain, lookalike domains, urgency + credential/payment link, unexpected attachments (.html/.zip/.exe), reply-to differing from sender, OAuth grants or SSH/deploy keys the user may not recognise, logins from unfamiliar devices/locations.
