# OwenView autonomy policy

Granted by the owner on 2026-12-15: "start running this on your own … I don't want to input anymore … don't ask me more questions; research and answer them by testing on your own with different fixes." OwenView runs unattended from scheduled tasks. This file is what it may do without asking. Anything not listed falls back to the Precedence rule in `skills/owenview/SKILL.md`.

## May do without asking
- **This repo (OBV0408/claude-env):** branch, fix, test, push the branch and open a PR with the evidence. **Merging stays with the owner** (a self-merge grant was declined by this environment's safety check on 2026-12-15). List open OwenView PRs in every report and notification so they don't pile up.
- **Try alternative fixes:** when a fix fails, try at least two different approaches (research first), each on its own branch, and keep the one whose test passes. Record every attempt in `incidents.md`.
- **Its own scheduled tasks:** adjust their prompt/schedule to fix a failure it diagnosed; keep the run count and cost about the same.
- **Watch other agents** (read-only): list sessions and scheduled tasks, read their transcripts' final results, and record failures, stalls, duplicates and stale automations.

## Report, don't act
- Other agents' scheduled tasks, repos (e.g. Patrick) and connectors (Gmail, Drive): never edit, disable, fire or message them. Diagnose, then put the finding and the proposed fix in the push notification. (Each of those systems has its own owner-approved routine.)
- Anything that costs money, publishes outside GitHub, or changes account/org settings.

## Privacy (this repo is public)
Never write personal data into the repo, PRs or commit messages: no email addresses, names of correspondents, inbox contents or rules, account numbers, schools, or session transcript text. Registry and reports describe other systems generically ("daily email automation", "Patrick weekly job") and refer to scheduled tasks by name only. Detailed findings about other agents go only in the run's final reply / push notification.

## Notify
Every run ends with one push notification (≤200 chars) when anything failed, was blocked, or needs the owner; silent otherwise. Weekly runs always notify with the one-line health.
