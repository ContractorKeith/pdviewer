#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

BASELINE=.swiftlint-baseline.json
status=0

count() { { grep -oE '"ruleIdentifier" *: *"no_comments"' || true; } | wc -l | tr -d ' '; }

if grep -rnE 'swiftlint:(disable|enable).*no_comments' pdviewer pdviewerTests pdviewerUITests; then
  echo "error: no_comments may not be disabled inline" >&2
  status=1
fi

if grep -nE '^[[:space:]]*//' scripts/*.swift ||
   grep -nE '^[[:space:]]*#([^!]|$)' scripts/*.sh Makefile project.yml .github/workflows/*.yml; then
  echo "error: comments are banned in scripts and build config; record the why in docs/adr/" >&2
  status=1
fi

base_ref="${1:-}"
if [ -n "$base_ref" ] && git cat-file -e "$base_ref:$BASELINE" 2>/dev/null; then
  base=$(git show "$base_ref:$BASELINE" | count)
  head=$(count < "$BASELINE")
  if [ "$head" -gt "$base" ]; then
    echo "error: comment baseline grew from $base to $head; delete the comment instead of baselining it" >&2
    status=1
  fi
  echo "comment baseline: $base on $base_ref, $head here"
fi

exit "$status"
