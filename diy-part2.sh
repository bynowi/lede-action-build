#!/bin/bash
set -euo pipefail

# Keep the sample WAN policies and cellular dialing inactive on fresh installs.
qmodem_config=feeds/qmodem/application/qmodem/files/etc/config/qmodem
mwan_config=feeds/packages/net/mwan3/files/etc/config/mwan3
sed -i -E "s/^([[:space:]]*option enable_dial[[:space:]]+)'1'/\1'0'/" "$qmodem_config"
grep -Eq "option enable_dial[[:space:]]+'0'" "$qmodem_config"
sed -i -E "s/^([[:space:]]*option enabled[[:space:]]+)'1'/\1'0'/" "$mwan_config"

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

# Fluent 的 package 分支直接提供可编译的完整主题。
bash "$GITHUB_WORKSPACE/scripts/retry.sh" git clone --depth 1 -b package \
  https://github.com/LazuliKao/luci-theme-fluent.git "$temp_dir/fluent"
test -s "$temp_dir/fluent/luci-theme-fluent/Makefile"
git -C "$temp_dir/fluent" rev-parse HEAD > fluent.commit
cp "$temp_dir/fluent/manifest.json" fluent-source.json
mv "$temp_dir/fluent/luci-theme-fluent" package/luci-theme-fluent
# Lean 默认选入 Design，LuCI 集合还会强制依赖 Bootstrap。
sed -i -E 's/\<(luci-theme-design|luci-app-design-config)\>//g' include/target.mk
sed -i 's/+luci-theme-bootstrap\>/+luci-theme-fluent/g' feeds/luci/collections/luci-light/Makefile
install -Dm755 "$GITHUB_WORKSPACE/scripts/fluent-defaults.sh" files/etc/uci-defaults/zzzz-mihome-fluent
