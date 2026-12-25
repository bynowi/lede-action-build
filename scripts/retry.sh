#!/bin/bash
set -eu
for attempt in 1 2 3; do
  if "$@"; then
    exit 0
  fi
  if (( attempt < 3 )); then
    echo "::warning::$1 failed (attempt $attempt/3), retrying"
    sleep "$((attempt * 10))"
  fi
done
exit 1
