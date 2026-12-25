#!/bin/bash
set -euo pipefail
# =================================================================
# OpenWrt DIY script part 1 (Before Update feeds)
# =================================================================

# 开启 helloworld 源
sed -i 's/^#src-git helloworld/src-git helloworld/g' feeds.conf.default
grep -q '^src-git helloworld ' feeds.conf.default

# Use the reviewed QModem revision so driver defaults do not change between builds.
echo 'src-git qmodem https://github.com/FUjr/QModem.git^cf4185da37e4b4c55d91508b359baaccb0ed8a86' >> feeds.conf.default
