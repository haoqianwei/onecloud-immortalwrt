#!/bin/sh
# Read-only checks on the Armbian host.
set -u
parent=${1:-eth0}
result=0
check() {
    label=$1
    shift
    if "$@" >/dev/null 2>&1; then
        echo "[OK] $label"
    else
        echo "[WARN] $label"
        result=1
    fi
}
echo "Host: $(uname -smr)"
check "ARMv7 host" test "$(uname -m)" = armv7l
check "Docker daemon" docker info
check "Compose plugin" docker compose version
check "Network interface $parent" ip link show dev "$parent"
check "TUN device" test -c /dev/net/tun
for module in macvlan tun nft_tproxy nft_socket nf_tproxy_ipv4 inet_diag tcp_diag udp_diag nft_redir; do
    if [ -d "/sys/module/$module" ]; then
        echo "[OK] $module loaded"
    else
        check "$module available (dry run)" modprobe -n "$module"
    fi
done
exit "$result"
