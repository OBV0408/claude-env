#!/usr/bin/env bash
# Latest failed Actions run on a branch -> failed jobs/steps -> tail of error lines. REST only.
# Usage: ci-failures.sh OWNER/REPO [BRANCH]   (BRANCH defaults to the current git branch, else main)
set -euo pipefail
R=${1:?OWNER/REPO}; B=${2:-$(git branch --show-current 2>/dev/null || true)}; B=${B:-main}

RUN=$(gh api "repos/$R/actions/runs?branch=$B&status=failure&per_page=1" --jq '.workflow_runs[0] | "\(.id)\t\(.name)\t\(.head_sha[:7])\t\(.created_at)\t\(.html_url)"')
[[ -z "$RUN" || "$RUN" == null* ]] && { echo "No failed runs on $B."; exit 0; }
IFS=$'\t' read -r ID NAME SHA WHEN URL <<<"$RUN"
echo "## Failed run: $NAME  ($SHA, $WHEN)"; echo "$URL"

gh api "repos/$R/actions/runs/$ID/jobs?filter=latest&per_page=100" \
  --jq '.jobs[] | select(.conclusion=="failure") | "\(.id)\t\(.name)\t\([.steps[] | select(.conclusion=="failure") | .name] | join(", "))"' |
while IFS=$'\t' read -r JID JNAME STEPS; do
  echo; echo "### Job: $JNAME   failed step(s): ${STEPS:-?}"
  # Logs endpoint redirects to a signed URL; gh api follows it. Keep only error-ish lines, strip timestamps.
  gh api "repos/$R/actions/jobs/$JID/logs" 2>/dev/null \
    | sed -E 's/^[0-9T:.-]+Z //' \
    | grep -nEi 'error|fail|exception|traceback|assert|panic|exit code [1-9]|##\[error\]' \
    | grep -vEi 'continue-on-error|::group::|-error-?handling' \
    | tail -25 || echo "  (log unavailable: may have expired or need admin rights)"
done
