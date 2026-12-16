#!/usr/bin/env bash
set -euo pipefail
archive=$1
profile=$2
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
gzip -t "$archive"
tar --no-same-owner -xzf "$archive" -C "$tmp"
for entry in sbin/init usr/bin/docker-entrypoint.sh usr/bin/onecloud-network etc/uci-defaults/99-docker-init; do
  test -x "$tmp/$entry" || { echo "Missing executable: $entry" >&2; exit 1; }
done
if grep -E '__LAN_[A-Z]+__' "$tmp/etc/uci-defaults/99-docker-init"; then exit 1; fi
core=$tmp/etc/openclash/core/clash_meta
if [[ $profile == lite ]]; then
  test ! -e "$tmp/etc/init.d/openclash"
else
  test -f "$tmp/etc/init.d/openclash"
fi
if [[ $profile == full ]]; then
  test -x "$core"
  file "$core" | grep -E 'ELF 32-bit .*ARM'
else
  test ! -e "$core"
fi
feeds=$tmp/etc/apk/repositories.d/distfeeds.list
grep -q '/packages/arm_cortex-a5_vfpv4/base/packages.adb$' "$feeds"
while read -r url; do
  case "$url" in
    ''|'#'*) continue ;;
    https://downloads.immortalwrt.org/releases/*/packages/arm_cortex-a5_vfpv4/*/packages.adb) ;;
    *) echo "Unexpected feed: $url" >&2; exit 1 ;;
  esac
  echo "Checking $url"
  curl -fsSIL --retry 3 --max-time 30 "$url" -o /dev/null || exit 1
done < "$feeds"
