#!/usr/bin/env bash
# Check that each invalid package set made the push step fail, and that nothing reached its feed.
set -euo pipefail

failed=false
for outcome in "extra .nupkg:$EXTRA_NUPKG" "missing .snupkg:$MISSING_SNUPKG" "extra .snupkg:$EXTRA_SNUPKG" "mismatched .snupkg:$MISMATCHED_SNUPKG"; do
  name=${outcome%%:*}
  result=${outcome##*:}
  if [ "$result" != failure ]; then
    echo "::error::Expected the push with a $name to fail, got '$result'"
    failed=true
  fi
done

shopt -s nullglob
pushed=("$RUNNER_TEMP/feed-rejected"/*)
if [ "${#pushed[@]}" -ne 0 ]; then
  echo "::error::A rejected package set still pushed files: ${pushed[*]}"
  failed=true
fi

if [ "$failed" = true ]; then
  exit 1
fi
echo "Every invalid package set was rejected."
