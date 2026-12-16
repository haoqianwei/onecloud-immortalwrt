#!/usr/bin/env bash
set -euo pipefail
profile=$1
target=openwrt/bin/targets/amlogic/meson8b
shopt -s nullglob
# ImmortalWrt also emits a device-specific targz archive without a manifest.
# Only publish the rootfs sharing its prefix with the package inventory.
manifests=("$target"/*.manifest)
if (( ${#manifests[@]} != 1 )); then
  echo "Expected one package manifest in $target" >&2
  ls -lh "$target"
  exit 1
fi
prefix=${manifests[0]%.manifest}
archives=()
for candidate in "$prefix"-rootfs.tar{,.gz}; do
  if [[ -f $candidate ]]; then archives+=("$candidate"); fi
done
if (( ${#archives[@]} != 1 )); then
  echo "Expected one rootfs matching ${manifests[0]}" >&2
  ls -lh "$target"
  exit 1
fi
echo "Packaging ${archives[0]} with ${manifests[0]}"
mkdir out
archive=out/immortalwrt-onecloud-rootfs.tar.gz
if [[ ${archives[0]} == *.gz ]]; then
  cp "${archives[0]}" "$archive"
else
  gzip -nc "${archives[0]}" > "$archive"
fi
scripts/verify-rootfs.sh "$archive" "$profile"
cp "${manifests[0]}" out/packages.manifest
cp openwrt/.config out/config.txt
(cd openwrt && ./scripts/feeds list -fs) > out/feeds.buildinfo
ref=$(cat openwrt/.upstream-ref)
core=null
if [[ $profile == full ]]; then core=$(cat openwrt/.mihomo.json); fi
plugin=$(awk '$1=="luci-app-openclash" {print $NF}' out/packages.manifest)
if [[ $profile != lite ]]; then test -n "$plugin"; fi
jq -n --arg ref "$ref" --arg commit "$(git -C openwrt rev-parse HEAD)" \
  --arg builder "$(git rev-parse HEAD)" --arg profile "$profile" \
  --arg date "$(date -u +%FT%TZ)" --arg plugin "$plugin" --argjson core "$core" \
  '{immortalwrt:$ref,immortalwrt_commit:$commit,builder_commit:$builder,
    profile:$profile,architecture:"arm_cortex-a5_vfpv4",build_date:$date,
    openclash:$plugin,mihomo:$core}' > out/build-info.json
(cd out && sha256sum ./* > sha256sums.txt)
