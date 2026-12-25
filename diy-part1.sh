#!/bin/bash
set -euo pipefail
source "$GITHUB_WORKSPACE/versions.conf"

# Use the upstream URLs, replacing every branch with a reviewed revision.
echo 'src-git qmodem https://github.com/FUjr/QModem.git' >> feeds.conf.default
while read -r type name url extra; do
    [[ -z "$type" || "$type" == '#'* ]] && continue
    [[ "$type" == src-git && -z "$extra" && $name =~ ^[a-z]+$ ]]
    key="${name^^}_COMMIT"
    revision=${!key}
    [[ $revision =~ ^[0-9a-f]{40}$ ]]
    echo "src-git $name ${url%%[;^]*}^$revision"
done < feeds.conf.default > feeds.conf
