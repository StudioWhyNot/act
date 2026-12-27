#!/usr/bin/env bash
# Check that each expected package reached the local folder feeds.
set -euo pipefail

for feed in feed-symbols feed-no-symbols; do
  for id in ${PACKAGE_IDS:?}; do
    file="$RUNNER_TEMP/$feed/$id.1.0.0.nupkg"
    if [ ! -f "$file" ]; then
      echo "::error::$file was not pushed"
      ls -lR "$RUNNER_TEMP/$feed"
      exit 1
    fi
  done
  echo "$feed contains the expected packages."
done
