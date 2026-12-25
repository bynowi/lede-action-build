#!/bin/bash
set -euo pipefail

required=(
  luci-theme-fluent luci-i18n-fluent-zh-cn
  luci-app-rp-pppoe-server luci-app-ramfree luci-app-openclash
  luci-app-zerotier luci-app-dockerman luci-app-p910nd
  syncthing luci-app-syncthing luci-i18n-syncthing-zh-cn
  kmod-usb-net-rndis kmod-usb-net-cdc-ncm kmod-usb-net-cdc-mbim
  kmod-usb-net-qmi-wwan kmod-usb-net-huawei-cdc-ncm
  kmod-usb-serial-option kmod-usb-serial-wwan kmod-usb-serial-qualcomm
  lm-sensors smartmontools htop ethtool iperf3 tcpdump pciutils usbutils
  block-mount e2fsprogs parted blkid flock wipefs partx-utils dockerd
)
case "$1" in
  *.manifest) packages=$(awk '{print $1}' "$1") ;;
  *.config) packages=$(sed -n 's/^CONFIG_PACKAGE_\(.*\)=y$/\1/p' "$1") ;;
  *) exit 2 ;;
esac
failed=0
while IFS= read -r pkg; do
  case "$pkg" in
    luci-theme-fluent) continue ;;
    luci-theme-*|luci-app-argon-config|luci-app-design-config|luci-i18n-argon-config-*|luci-i18n-design-config-*)
      echo "::error::$1 unexpected theme package: $pkg"
      failed=1
      ;;
  esac
done <<< "$packages"
for pkg in "${required[@]}"; do
  if ! grep -Fxq "$pkg" <<< "$packages"; then
    echo "::error::$1 missing $pkg"
    failed=1
  fi
done
exit "$failed"
