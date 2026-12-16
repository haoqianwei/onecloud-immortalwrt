#!/usr/bin/env bash
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export PATH="$tmp:$PATH"
mkdir -p "$tmp/root/sbin" "$tmp/root/etc/apk/repositories.d"
cp -R files/. "$tmp/root/"
cp files/usr/bin/docker-entrypoint.sh "$tmp/root/sbin/init"
cat > "$tmp/curl" <<'MOCK'
#!/bin/sh
exit "${CURL_STATUS:-0}"
MOCK
chmod +x "$tmp/curl"
feeds=$tmp/root/etc/apk/repositories.d/distfeeds.list
echo 'https://downloads.immortalwrt.org/releases/25.12.2/packages/arm_cortex-a5_vfpv4/base/packages.adb' > "$feeds"
tar -czf "$tmp/lite.tar.gz" -C "$tmp/root" .
scripts/verify-rootfs.sh "$tmp/lite.tar.gz" lite
if CURL_STATUS=22 scripts/verify-rootfs.sh "$tmp/lite.tar.gz" lite; then exit 1; fi
if scripts/verify-rootfs.sh "$tmp/lite.tar.gz" full; then exit 1; fi
echo 'https://downloads.immortalwrt.org/releases/25.12.2/targets/amlogic/meson8b/packages/packages.adb' >> "$feeds"
tar -czf "$tmp/bad.tar.gz" -C "$tmp/root" .
if scripts/verify-rootfs.sh "$tmp/bad.tar.gz" lite; then exit 1; fi
echo 'Rootfs tests passed'

# Reproduce the two archives and single manifest produced by 25.12.2.
cp -R scripts "$tmp/"
cd "$tmp"
target=openwrt/bin/targets/amlogic/meson8b
mkdir -p "$target" openwrt/scripts
prefix=$target/immortalwrt-amlogic-meson8b
cp lite.tar.gz "$prefix-full-rootfs.tar.gz"
cp bad.tar.gz "$prefix-thunder-onecloud-targz-rootfs.tar.gz"
echo 'luci - 1' > "$prefix-full.manifest"
echo v25.12.2 > openwrt/.upstream-ref
touch openwrt/.config
printf '#!/bin/sh\necho fixture\n' > git
cp git openwrt/scripts/feeds
chmod +x git openwrt/scripts/feeds
scripts/collect.sh lite
cmp lite.tar.gz out/immortalwrt-onecloud-rootfs.tar.gz
cmp "$prefix-full.manifest" out/packages.manifest
(cd out && sha256sum -c sha256sums.txt)
mv out verified
mv "$prefix-full.manifest" "$prefix-unmatched.manifest"
if scripts/collect.sh lite; then exit 1; fi
echo 'Collection tests passed'
