#!/usr/bin/env bash
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export PATH="$tmp:$PATH"
export LOG="$tmp/log"
unset LAN_IP LAN_GW LAN_PREFIX
cat > "$tmp/ip" <<'MOCK'
#!/bin/sh
case "$*" in
  *addr*) echo '2: eth0 inet 192.168.3.250/23 brd 192.168.3.255 scope global eth0' ;;
  *route*) echo 'default via 192.168.2.1 dev eth0' ;;
esac
MOCK
cat > "$tmp/uci" <<'MOCK'
#!/bin/sh
echo "$*" >> "$LOG"
[ "$*" != "${FAIL_AT:-}" ] || exit 1
[ "$1" != -q ] || shift
case "$*" in
  'get firewall.@zone[0].name') echo wan ;;
  'get firewall.@zone[1].name') echo lan ;;
  'get firewall.@zone[1].masq'|'get dhcp.lan.ignore') echo 1 ;;
  'get firewall.@zone[0]'|'get firewall.@zone[1]'|'get system.@system[0]'|'get firewall.@defaults[0]') echo ok ;;
  'get network.lan.ipaddr') echo 192.168.3.250 ;;
  get*) exit 1 ;;
esac
MOCK
printf '#!/bin/sh\nexit 0\n' > "$tmp/logger"
chmod +x "$tmp/ip" "$tmp/uci" "$tmp/logger"
net=files/usr/bin/onecloud-network
"$net" > "$tmp/lan"
grep -Fx '192.168.3.250 255.255.254.0 192.168.2.1' "$tmp/lan"
LAN_IP=10.0.0.2 LAN_PREFIX=24 LAN_GW=10.0.0.1 "$net" | grep -Fx '10.0.0.2 255.255.255.0 10.0.0.1'
for arg in LAN_GW=192.168.5.1 LAN_IP=192.168.3.255 LAN_PREFIX=33 LAN_IP=invalid LAN_GW=192.168.3.250; do
    if env "$arg" "$net"; then echo "unexpected success: $arg"; exit 1; fi
done
sed "s|/etc/onecloud-lan|$tmp/lan|" files/etc/uci-defaults/99-docker-init > "$tmp/init"
sh "$tmp/init"
grep -Fx 'set firewall.@zone[1].masq=1' "$LOG"
grep -Fx 'set network.lan.netmask=255.255.254.0' "$LOG"
grep -Fx 'set dhcp.lan.ra=disabled' "$LOG"
for fail in 'commit network' 'set dhcp.lan.ignore=1' '-q get firewall.@zone[1]'; do
    if FAIL_AT="$fail" sh "$tmp/init"; then echo "unexpected success: $fail"; exit 1; fi
done
echo "Initialization tests passed"
