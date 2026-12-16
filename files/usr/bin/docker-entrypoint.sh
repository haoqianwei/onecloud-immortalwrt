#!/bin/sh
set -eu
if [ -f /etc/uci-defaults/99-docker-init ]; then
    /usr/bin/onecloud-network > /etc/onecloud-lan
fi
exec /sbin/init
