# OneCloud ImmortalWrt (Docker 极简原版 + OpenClash)

面向玩客云 WS1608（Amlogic S805，32 位 ARM Cortex-A5，`arm_cortex-a5_vfpv4`）的**极简纯净版 ImmortalWrt 25.12 + OpenClash** Docker Rootfs 自动构建仓库。

## 特点

- **纯官方稳定版源码**：默认自动拉取 [`immortalwrt/immortalwrt`](https://github.com/immortalwrt/immortalwrt) 最新 `v25.12.x` 正式 Release Tag（如 `v25.12.2`，而非 SNAPSHOT 分支），无个人魔改、无额外第三方 feeds。
- **仅预装 OpenClash**：保留官方原版 LuCI（Bootstrap 主题）+ 简体中文 + `luci-app-openclash`（及其运行所需的 `dnsmasq-full` / `curl` / `bash` / `ruby` 等基础依赖），其余全部留白。
- **内置 Meta 核心**：构建时默认自动预置最新版 `mihomo`（`linux-armv7`）到 `/etc/openclash/core/clash_meta`，启动后无需再从 GitHub 下载内核。
- **官方软件源原生匹配**：`CPU_SUBTYPE=vfpv4`，产出 `arm_cortex-a5_vfpv4` 架构，与 ImmortalWrt 25.12 官方 `apk` 软件源完全一致。
- **Docker 旁路由开箱即用**：首次启动自动使用 `eth0` 直连、关闭 LAN DHCP/RA、关闭与容器宿主内核冲突的流卸载和 FullCone、开启 LAN 动态伪装（`masq`）；root 密码默认为空。

## 构建方法

1. 将本仓库推送到你自己的 GitHub 仓库。
2. 打开仓库的 **Actions** → **Build OneCloud ImmortalWrt Docker Rootfs** → 点击 **Run workflow**。
3. 按需填写默认 `lan_ip` / `lan_gw`（默认 `192.168.31.250` / `192.168.31.1`），等待编译完成即可在 **Releases** 下载 `immortalwrt-onecloud-rootfs.tar.gz`，或直接从 **GHCR** 拉取镜像。

## 在玩客云 Armbian 上部署（Docker + macvlan）

> 请将下面命令中的 `192.168.31.0/24`、`192.168.31.1`、`192.168.31.250` 替换为你自己局域网的网段、主路由 IP 和容器 IP。

### 1. 开启网卡混杂模式并创建 macvlan 网络

```bash
ip link set eth0 promisc on

docker network create -d macvlan \
  --subnet=192.168.31.0/24 \
  --gateway=192.168.31.1 \
  -o parent=eth0 \
  macnet
```

### 2. 拉取 GHCR 镜像并启动容器（推荐）

> **首次使用提示**：第一次推送到 GHCR 后，如果包默认是私有的，去 GitHub 仓库右侧 **Packages → onecloud-immortalwrt → Package settings → Change visibility** 改为 **Public**，之后在 Armbian 上无需登录即可直接拉取。

```bash
docker run -d \
  --name immortalwrt \
  --restart always \
  --network macnet \
  --ip 192.168.31.250 \
  --privileged \
  ghcr.io/haoqianwei/onecloud-immortalwrt:latest
```

*（备用方式：也可从 Releases 下载 `immortalwrt-onecloud-rootfs.tar.gz`，执行 `docker import --change 'CMD ["/sbin/init"]' immortalwrt-onecloud-rootfs.tar.gz onecloud-immortalwrt:25.12` 后再启动容器。）*

### 3. 访问与配置 OpenClash

- 浏览器访问 `http://192.168.31.250`（默认无密码，首次登录请设置密码）。
- 进入 **服务 → OpenClash**，直接添加订阅配置并启动即可（已预置 Meta 核心）。

### 4. 让混杂模式与内核模块开机自启（Armbian 宿主机）

```bash
cat <<'EOF' > /etc/modules-load.d/openwrt-docker.conf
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

cat <<'EOF' > /etc/systemd/system/eth0-promisc.service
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

systemctl daemon-reload
systemctl enable --now eth0-promisc.service
```
