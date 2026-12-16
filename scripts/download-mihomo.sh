#!/usr/bin/env bash
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
if [[ -n ${MIHOMO_RELEASE_FILE:-} ]]; then
  cp "$MIHOMO_RELEASE_FILE" "$tmp/release"
else
  curl -fsSL --retry 3 https://api.github.com/repos/MetaCubeX/mihomo/releases/latest > "$tmp/release"
fi
version=$(jq -er '.tag_name' "$tmp/release")
[[ $version =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]
asset=$(jq -ce --arg name "mihomo-linux-armv7-$version.gz" \
  '.assets[] | select(.name == $name)' "$tmp/release")
hash=$(jq -er '.digest | sub("^sha256:";"")' <<< "$asset")
[[ $hash =~ ^[a-f0-9]{64}$ ]]
curl -fsSL --retry 3 "https://github.com/MetaCubeX/mihomo/releases/download/$version/mihomo-linux-armv7-$version.gz" -o "$tmp/core.gz"
echo "$hash  $tmp/core.gz" | sha256sum -c -
gzip -dc "$tmp/core.gz" > "$tmp/core"
mkdir -p openwrt/files/etc/openclash/core
install -m755 "$tmp/core" openwrt/files/etc/openclash/core/clash_meta
jq -n --arg version "$version" --arg sha "$hash" \
  '{version:$version,archive_sha256:$sha}' > openwrt/.mihomo.json
