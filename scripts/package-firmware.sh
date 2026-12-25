#!/bin/bash
set -euo pipefail

target=bin/targets/x86/64
output=../firmware
mkdir -p "$output"
for manifest in "$target"/*.manifest; do
  test -s "$manifest"
  bash "$GITHUB_WORKSPACE/scripts/check-packages.sh" "$manifest"
  cp "$manifest" "$output/"
done
for fs in ext4 squashfs; do
  for image in "$target"/*-"$fs"-combined-efi.img.gz; do
    test -s "$image" || { echo "::error::Missing $fs EFI image"; exit 1; }
  done
done
# LEDE 在 gzip 流之后追加升级元数据，按构建系统生成的完整镜像摘要核对。
(
  cd "$target"
  for image in *.img.gz; do
    test -s "$image"
    awk -v file="$image" '$2 == file || $2 == "*" file || $2 == "./" file || $2 == "*./" file' sha256sums |
      sha256sum -c -
  done
)
cp "$target"/*.img.gz "$output/"
cp .config "$output/build.config"
cp "$GITHUB_WORKSPACE/versions.conf" "$output/"
{
  echo "MIHOME $FIRMWARE_VERSION $GITHUB_SHA"
  echo "Modem $MODEM_PROFILE"
  echo "LEDE $LEDE_COMMIT"
  echo "OpenClash $(cat openclash.commit)"
  echo "Fluent package $(cat fluent.commit)"
  jq -r '"Fluent \(.version) source \(.sourceCommit)"' fluent-source.json
  if ! grep '^kernel ' "$target"/*.manifest; then
    cat build_dir/target-*/linux-x86_64/linux-*/include/config/kernel.release
  fi
  for feed in feeds/*/; do
    if [[ -e "$feed.git" ]]; then
      revision=$(git -C "$feed" rev-parse HEAD)
      echo "$feed $revision"
    fi
  done
} > "$output/versions.txt"

cd "$output"
sha256sum -- *.img.gz *.manifest build.config versions.conf versions.txt > sha256sums
sha256sum -c sha256sums
