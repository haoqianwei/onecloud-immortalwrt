#!/usr/bin/env bash
set -euo pipefail
profile=${1:-full}
cd openwrt
cp ../config/onecloud.config .config
case "$profile" in
  full) (cd .. && scripts/download-mihomo.sh) ;;
  no-core) ;;
  lite) ;;
  *) echo "Unknown profile" >&2; exit 1 ;;
esac
if [[ $profile != full && -e files/etc/openclash/core/clash_meta ]]; then
  echo "Use a clean build tree for each profile" >&2
  exit 1
fi
./scripts/feeds update -a
./scripts/feeds install -a
if [[ $profile != lite ]]; then
  cat ../config/openclash.config >> .config
fi
export CCACHE_MAXSIZE=2G
make defconfig
grep -Fxq 'CONFIG_PACKAGE_luci=y' .config
grep -Fxq 'CONFIG_PACKAGE_curl=y' .config
if [[ $profile != lite ]]; then
  grep -Fxq 'CONFIG_PACKAGE_luci-app-openclash=y' .config
  grep -Fxq 'CONFIG_PACKAGE_dnsmasq-full=y' .config
fi
make download -j"$(nproc)"
make -j"$(nproc)" || make -j1 V=s
cd ..
scripts/collect.sh "$profile"
