#!/bin/bash
set -euo pipefail

required=(
  luci-theme-design luci-theme-argon luci-app-argon-config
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
for pkg in "${required[@]}"; do
  if ! grep -Fxq "$pkg" <<< "$packages"; then
    echo "::error::$1 missing $pkg"
    failed=1
  fi
done
exit "$failed"
