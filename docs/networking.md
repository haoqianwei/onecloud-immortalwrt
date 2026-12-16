# 部署与网络排查

## Docker CLI

示例使用主路由 `192.168.31.1` 和旁路由 `192.168.31.250`。先确认镜像支持自动识别网络，替换示例地址和父网口。Compose 与下面的 CLI 方式二选一，避免重复创建重叠网段。

```bash
sudo ip link set eth0 promisc on
docker network create -d macvlan --subnet=192.168.31.0/24 \
  --gateway=192.168.31.1 -o parent=eth0 macnet
docker run -d --name immortalwrt --restart unless-stopped \
  --network macnet --ip 192.168.31.250 --privileged \
  ghcr.io/haoqianwei/onecloud-immortalwrt:latest
```

容器内部网口为 `eth0`，与宿主机网口名无关。首次启动前可用 `-e LAN_IP=... -e LAN_PREFIX=24 -e LAN_GW=...` 覆盖检测值。请保持与 Docker 分配一致，前缀支持 1 到 30。初始化完成后以 UCI 为准。

## 导入新版 rootfs

将同一次构建的所有附件放在同一目录，核对校验和后执行以下命令。将上面 `docker run` 最后一行替换为 `onecloud:local`。

```bash
sha256sum -c sha256sums.txt
docker import --platform linux/arm/v7 --change 'CMD ["/usr/bin/docker-entrypoint.sh"]' \
  immortalwrt-onecloud-rootfs.tar.gz onecloud:local
```

旧包没有该入口脚本，使用原发布说明中的 `/sbin/init`。

## 常见问题

| 现象 | 检查方法 |
|---|---|
| 宿主机访问不了 LuCI | macvlan 默认隔离宿主机父接口和容器，先从另一台 LAN 设备访问。 |
| 所有设备都访问不了 | 用 `ip route` 核对父接口和网段，查主路由租约与静态地址，确认交换机允许同端口多个 MAC。核对镜像是否为旧版。 |
| 容器反复重启 | 用 `docker compose logs --tail 80` 检查地址校验错误，确认已配置 IPv4 默认网关。 |
| 初始化失败 | 用 `docker compose exec immortalwrt logread` 查看 OneCloud 日志。检查 `uci show network.lan` 和 `uci show dhcp.lan`，修复后重启以重试未完成的初始化。 |
| OpenClash 缺少模块 | 在宿主机运行 `scripts/check-host.sh`。按所用模式检查 TUN、nftables 和 TProxy。内建模块可能不出现在 lsmod 中。 |
| apk 更新失败 | 检查 DNS、系统时间和 `/etc/apk/repositories.d/distfeeds.list`。本项目使用通用用户态包，宿主机驱动应从 Armbian 获取。 |
| 想停止使用旁路由 | 先把客户端网关和 DNS 改回主路由或恢复 DHCP，再停止容器。 |

## 宿主机开机设置

以下为可选配置。先确认宿主机存在所列模块和 `/usr/sbin/ip`，只保留需要的模块，网卡名按实际情况替换。写入前检查同名文件，避免覆盖已有配置。

```bash
sudo tee /etc/modules-load.d/openwrt-docker.conf <<'EOF'
macvlan
tun
nft_tproxy
nft_socket
nf_tproxy_ipv4
nf_tproxy_ipv6
inet_diag
tcp_diag
udp_diag
nft_redir
EOF

sudo tee /etc/systemd/system/eth0-promisc.service <<'EOF'
[Unit]
Description=Enable promiscuous mode on eth0 for Docker macvlan
After=network-online.target
Wants=network-online.target
Before=docker.service

[Service]
Type=oneshot
ExecStart=/usr/sbin/ip link set eth0 promisc on
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl daemon-reload
sudo systemctl enable --now eth0-promisc.service
```
