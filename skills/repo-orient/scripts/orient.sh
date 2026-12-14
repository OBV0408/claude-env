#!/usr/bin/env bash
# Bounded repo summary: structure and metadata only, never file bodies.
set -uo pipefail
cd "${1:-.}" || exit 1
inrepo=0; git rev-parse --is-inside-work-tree >/dev/null 2>&1 && inrepo=1
files() { if ((inrepo)); then git ls-files; else find . -type f -not -path '*/.git/*' -not -path '*/node_modules/*' | sed 's|^\./||'; fi; }

echo "## Repo: $(basename "$PWD")  ($(files | wc -l) files)"
((inrepo)) && echo "branch: $(git branch --show-current 2>/dev/null)  last commit: $(git log -1 --format='%cs %s' 2>/dev/null | cut -c1-80)"

echo; echo "## Files by extension (top 12)"
files | sed -n 's/.*\.\([A-Za-z0-9]\{1,8\}\)$/\1/p' | sort | uniq -c | sort -rn | head -12 | awk '{printf "%s:%s  ", $2, $1} END {print ""}'

echo; echo "## Top-level layout"
files | awk -F/ '{print (NF>1 ? $1"/" : $1)}' | sort | uniq -c | sort -rn | head -15 | awk '{printf "  %-30s %s\n", $2, $1}'

echo; echo "## Manifests / build files"
files | grep -E '(^|/)(package\.json|pyproject\.toml|setup\.py|requirements[^/]*\.txt|Cargo\.toml|go\.mod|pom\.xml|build\.gradle(\.kts)?|Gemfile|composer\.json|Makefile|justfile|Dockerfile|docker-compose[^/]*\.ya?ml|\.tool-versions|uv\.lock)$' \
  | grep -v node_modules | head -20 | sed 's/^/  /'

echo; echo "## Agent/contributor docs"
files | grep -iE '(^|/)(CLAUDE|AGENTS|CONTRIBUTING|ARCHITECTURE)\.md$' | head -10 | sed 's/^/  /'

echo; echo "## CI / tests"
echo "  test-like files: $(files | grep -cE '(^|/)(tests?|__tests__|spec)/|(_test|\.test|\.spec)\.[a-z]+$|(^|/)test_[^/]+\.py$')"
files | grep -E '^\.github/workflows/|^\.gitlab-ci\.yml$|^\.circleci/|^Jenkinsfile$' | head -12 | sed 's/^/  /'

echo; echo "## Likely entry points"
files | grep -E '(^|/)(main|index|app|server|cli|__main__|manage)\.(py|ts|js|tsx|go|rs|java|rb)$|(^|/)src/main/java/.*Application\.java$|(^|/)cmd/[^/]+/main\.go$' \
  | grep -v node_modules | head -12 | sed 's/^/  /'

readme=$(files | grep -iE '^readme(\.md)?$' | head -1)
if [[ -n "$readme" ]]; then echo; echo "## README headings"; grep -E '^#{1,3} ' "$readme" | head -15 | sed 's/^/  /'; fi

if ((inrepo)); then
  echo; echo "## Hotspots (most-changed files, last 300 commits)"
  git log -300 --name-only --format= 2>/dev/null | grep -v '^$' | sort | uniq -c | sort -rn | head -10 | awk '{printf "  %4s  %s\n", $1, $2}'
  shallow=$(git rev-parse --is-shallow-repository 2>/dev/null); [[ "$shallow" == true ]] && echo "  (shallow clone: history is partial)"
fi
