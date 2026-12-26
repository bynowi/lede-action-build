#!/bin/bash
set -euo pipefail
[[ $AUTO_STORAGE == false ]] && exit 0
[[ $AUTO_STORAGE == true && $AUTO_PARTITION =~ ^(true|false)$ ]]
[[ $DATA_MOUNT_POINT =~ ^/mnt/[a-zA-Z0-9_-]+$ ]]
[[ $DATA_UUID =~ ^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$ ]]

for file in etc/uci-defaults/99-mihome-storage etc/uci-defaults/99-mihome-services etc/init.d/mihome-storage usr/sbin/mihome-storage; do
  install -Dm755 "$GITHUB_WORKSPACE/files/$file" "files/$file"
done
mkdir -p files/usr/share
printf 'target=%s\nknown_uuid=%s\nauto_partition=%s\n' \
  "$DATA_MOUNT_POINT" "$DATA_UUID" "$AUTO_PARTITION" > files/usr/share/mihome-storage.conf

# Apply guards to the packages during the build, before any first-boot service starts.
docker=feeds/packages/utils/dockerd/files/dockerd.init
automount=package/lean/automount/files/15-automount
grep -Fxq 'start_service() {' "$docker"
grep -Fq 'device=${DEVPATH##*/}' "$automount"
sed -i '/^start_service() {$/a\    /usr/sbin/mihome-storage check || return 1' "$docker"
sed -i '/^device=/a\[ "$ACTION" != add ] || ! /usr/sbin/mihome-storage owns "$device" || return 0' "$automount"
grep -Fq 'mihome-storage owns' "$automount"
