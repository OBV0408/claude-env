#!/usr/bin/env bash
# One-screen PR summary via REST only. Usage: pr-context.sh OWNER/REPO NUMBER
set -euo pipefail
R=${1:?OWNER/REPO}; N=${2:?PR number}

gh api "repos/$R/pulls/$N" --jq '
  "## PR #\(.number): \(.title)",
  "state: \(.state)\(if .merged then " (merged)" elif .draft then " (draft)" else "" end)  author: \(.user.login)  \(.head.ref) -> \(.base.ref)",
  "+\(.additions) -\(.deletions) in \(.changed_files) files, \(.commits) commits  mergeable: \(.mergeable_state // "unknown")",
  "",
  ((.body // "") | if length > 600 then .[:600] + " …" else . end)'
SHA=$(gh api "repos/$R/pulls/$N" --jq .head.sha)

echo; echo "## Files (largest first, max 40)"
gh api --paginate "repos/$R/pulls/$N/files?per_page=100" --jq '.[] | "\(.additions + .deletions)\t+\(.additions) -\(.deletions)\t\(.status)\t\(.filename)"' \
  | sort -rn | head -40 | cut -f2-

echo; echo "## Checks on head ${SHA:0:7}"
gh api "repos/$R/commits/$SHA/check-runs?per_page=100" --jq '
  .check_runs | group_by(.conclusion // .status) | .[] | "\(.[0].conclusion // .[0].status): \(length)  \(map(.name) | if length > 6 then .[:6] + ["…"] else . end | join(", "))"'

echo; echo "## Reviews"
gh api "repos/$R/pulls/$N/reviews?per_page=100" --jq '[.[] | select(.state != "COMMENTED" or (.body|length) > 0)] | .[-8:][] | "\(.state) by \(.user.login): \((.body // "")[:160] | gsub("\n"; " "))"'

echo; echo "## Latest inline comments (max 10)"
gh api "repos/$R/pulls/$N/comments?per_page=100" --jq '.[-10:][] | "\(.path):\(.line // .original_line) \(.user.login): \(.body[:200] | gsub("\n"; " "))"'
