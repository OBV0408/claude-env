---
name: github-ops
description: Token-efficient GitHub work through the REST API — PR context and review, CI/Actions failure triage, issue triage, branch/commit analysis, opening PRs, Dependabot/security alerts. Use for any request involving a pull request, issue, workflow run, failing check, release, or repo metadata on GitHub (e.g. "why is CI red", "summarize PR 42", "open a PR", "triage open issues", "what changed on main this week").
---

# GitHub operations

Use `gh api` (REST). In Claude Code cloud sessions GraphQL is blocked, so `gh pr view/list`, `gh issue list`, `gh run view` may fail there; REST works everywhere. Always shape output with `--jq` — never dump raw JSON.

## Safety gates (ask the user first)
Merging, closing others' PRs/issues, deleting branches/releases/tags, force-push, editing repo settings/secrets/branch protection, re-running deploy workflows. Reading, commenting on the user's own PR, and opening draft PRs are fine when the task asks for them.

## Scripts (paths relative to this skill's folder)
- `scripts/pr-context.sh OWNER/REPO N` — one-screen PR summary: meta, per-file +/-, check-run conclusions, review states, latest review comments. Read only the diffs of files that matter next: `gh api repos/O/R/pulls/N/files --jq '.[] | select(.filename=="path") | .patch'`.
- `scripts/ci-failures.sh OWNER/REPO [BRANCH]` — latest failed workflow run on the branch → failed jobs and steps → last error-looking lines of each failed job log (bounded).

## Common calls
```bash
R=owner/repo
gh api "repos/$R/issues?state=open&per_page=50" --jq '.[] | select(.pull_request|not) | "#\(.number) [\(.labels|map(.name)|join(","))] \(.title)"'
gh api "repos/$R/commits?sha=main&since=$(date -u -d '7 days ago' +%FT%TZ)&per_page=100" --jq '.[] | "\(.sha[:7]) \(.commit.author.name): \(.commit.message|split("\n")[0])"'
gh api "repos/$R/compare/main...feature" --jq '{ahead:.ahead_by, behind:.behind_by, files:[.files[].filename]}'
gh api "repos/$R/dependabot/alerts?state=open" --jq '.[] | "\(.security_advisory.severity) \(.dependency.package.name): \(.security_advisory.summary)"'
gh api "repos/$R/code-scanning/alerts?state=open" --jq '.[] | "\(.rule.severity) \(.rule.id) \(.most_recent_instance.location.path)"'
# open a PR after pushing the branch (draft unless asked otherwise)
gh api "repos/$R/pulls" -f title='…' -f head='branch' -f base='main' -f body='…' -F draft=true --jq .html_url
```
Cloud sessions also expose review-thread routes: `GET repos/O/R/pulls/N/ccr/review_threads`, `POST …/ccr/comments/{id}/resolve`.

## Workflows
- **Review a PR**: pr-context → read the riskiest file diffs only → run tests locally if checked out → findings ranked by severity with file:line. Use the built-in `/code-review` for a deeper pass.
- **Fix CI**: ci-failures → reproduce the failing command locally (copy the step's `run:` from the workflow file) → fix → verify locally before pushing.
- **Issue triage**: list → group by label/theme → propose labels/priorities; apply changes only after the user agrees.
- **Big repo**: use the `repo-orient` skill before reading code.
