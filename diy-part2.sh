#!/bin/bash
set -euo pipefail
source "$GITHUB_WORKSPACE/versions.conf"

# Read LuCI's dropdown through its widget API and match rpcd's send_at key.
qres=feeds/qmodem/luci/luci-app-qmodem-next/htdocs/luci-static/resources
sed -i "s/document\.getElementById('at_port_' + modem\.id)\.value/select.getValue()/" "$qres/view/qmodem/debug.js"
sed -i 's/params\.use_ubus = use_ubus;/params.use_ubus_flag = use_ubus;/' "$qres/qmodem/qmodem.js"
grep -Fq 'var port = select.getValue();' "$qres/view/qmodem/debug.js"
grep -Fq 'params.use_ubus_flag = use_ubus;' "$qres/qmodem/qmodem.js"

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
bash "$GITHUB_WORKSPACE/scripts/checkout-source.sh" https://github.com/vernesong/OpenClash.git "$OPENCLASH_COMMIT" "$temp_dir/OpenClash"
test -s "$temp_dir/OpenClash/luci-app-openclash/Makefile"
git -C "$temp_dir/OpenClash" rev-parse HEAD > openclash.commit
rm -rf feeds/luci/applications/luci-app-openclash package/feeds/luci/luci-app-openclash package/luci-app-openclash
mv "$temp_dir/OpenClash/luci-app-openclash" package/luci-app-openclash

archive="$GITHUB_WORKSPACE/vendor/fluent.tar.gz"
echo "$FLUENT_SHA256  $archive" | sha256sum -c -
[[ $(git get-tar-commit-id < <(gzip -dc "$archive")) == "$FLUENT_COMMIT" ]]
mkdir "$temp_dir/fluent"
tar -xzf "$archive" -C "$temp_dir/fluent"
test -s "$temp_dir/fluent/luci-theme-fluent/Makefile"
echo "$FLUENT_COMMIT" > fluent.commit
cp "$temp_dir/fluent/manifest.json" fluent-source.json
mv "$temp_dir/fluent/luci-theme-fluent" package/luci-theme-fluent
# Lean 默认选入 Design，LuCI 集合还会强制依赖 Bootstrap。
sed -i -E 's/\<(luci-theme-design|luci-app-design-config)\>//g' include/target.mk
sed -i 's/+luci-theme-bootstrap\>/+luci-theme-fluent/g' feeds/luci/collections/luci-light/Makefile
install -Dm755 "$GITHUB_WORKSPACE/scripts/fluent-defaults.sh" files/etc/uci-defaults/zzzz-mihome-fluent
