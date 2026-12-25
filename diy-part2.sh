#!/bin/bash
set -euo pipefail

generate=package/base-files/files/bin/config_generate
defaults=package/lean/default-settings/files/zzz-default-settings
sed -i -E "s/192[.]168[.]1[.]1\\b/192.168.2.1/g; s/hostname='(OpenWrt|LEDE)'/hostname='MIHOME'/g" "$generate"
sed -i -E "s/hostname=LEDE/hostname=MIHOME/g; s/DISTRIB_DESCRIPTION='[^']*'/DISTRIB_DESCRIPTION='MIHOME Built by GitHub Actions ($(date +%Y.%m.%d))'/" "$defaults"
grep -Fq '192.168.2.1' "$generate"
grep -Fq "hostname='MIHOME'" "$generate"
grep -Fq 'MIHOME Built by GitHub Actions' "$defaults"

# 先确认上游包完整，再替换 feeds 提供的版本。
temp_dir=$(mktemp -d)
trap 'rm -rf "$temp_dir"' EXIT
bash "$GITHUB_WORKSPACE/scripts/retry.sh" git clone --depth 1 -b master \
  https://github.com/vernesong/OpenClash.git "$temp_dir/OpenClash"
test -s "$temp_dir/OpenClash/luci-app-openclash/Makefile"
git -C "$temp_dir/OpenClash" rev-parse HEAD > openclash.commit
rm -rf feeds/luci/applications/luci-app-openclash package/feeds/luci/luci-app-openclash package/luci-app-openclash
mv "$temp_dir/OpenClash/luci-app-openclash" package/luci-app-openclash
