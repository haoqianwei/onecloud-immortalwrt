#!/usr/bin/env bash
set -euo pipefail
ref=${1:-latest}
source_url=https://github.com/immortalwrt/immortalwrt.git
if [[ $ref == latest ]]; then
  ref=$(git ls-remote --tags --refs "$source_url" 'v25.12.*' |
    awk -F/ '$3 ~ /^v25\.12\.[0-9]+$/ {print $3}' | sort -V | tail -1)
fi
if ! [[ $ref =~ ^[a-zA-Z0-9][a-zA-Z0-9._/-]*$ ]] || ! git check-ref-format "refs/heads/$ref"; then
  echo "Invalid upstream ref" >&2
  exit 1
fi
git clone --depth 1 --branch "$ref" "$source_url" openwrt
cp -R target/linux/amlogic openwrt/target/linux/
mkdir -p openwrt/files
cp -R files/. openwrt/files/
# The custom board has no target index on the official APK server.
grep -Fq '%U/targets/%S/packages/packages.adb' openwrt/include/feeds.mk
sed -i '\|%U/targets/%S/packages/packages\.adb|d' openwrt/include/feeds.mk
# No video index is published for arm_cortex-a5_vfpv4 on 25.12.2.
sed -i '/^src-git[[:space:]]video[[:space:]]/d' openwrt/feeds.conf.default
printf '%s\n' "$ref" > openwrt/.upstream-ref
