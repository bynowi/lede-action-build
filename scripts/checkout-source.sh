#!/bin/bash
set -euo pipefail
url=$1
revision=$2
destination=$3
[[ $revision =~ ^[0-9a-f]{40}$ ]]
git init -q "$destination"
git -C "$destination" remote add origin "$url"
bash "$GITHUB_WORKSPACE/scripts/retry.sh" git -C "$destination" fetch --depth 1 origin "$revision"
git -C "$destination" checkout -q --detach "$revision"
