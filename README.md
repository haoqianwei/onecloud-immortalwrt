# OneCloud ImmortalWrt (Docker 极简原版)

面向玩客云 WS1608（Amlogic S805，32 位 ARM Cortex-A5，`arm_cortex-a5_vfpv4`）的**零预装纯净版 ImmortalWrt 25.12** Docker Rootfs 自动构建仓库。

## 特点

- **纯官方源码**：直接基于 [`immortalwrt/immortalwrt`](https://github.com/immortalwrt/immortalwrt) `openwrt-25.12` 分支编译，无个人魔改、无额外第三方 feeds。
- **零预装插件**：仅包含官方原版 LuCI（Bootstrap 主题）+ 简体中文 + `dnsmasq-full` + `curl`，其余全部留白按需自装。
- **官方软件源原生匹配**：`CPU_SUBTYPE=vfpv4`，产出 `arm_cortex-a5_vfpv4` 架构，与 ImmortalWrt 25.12 官方 `apk` 软件源完全一致；同时内置 `kmod-tun` / `kmod-nft-tproxy` / `kmod-nft-socket` / `kmod-inet-diag` 元数据，方便后续按需安装代理插件。
- **旁路由友好**：首次启动自动关闭 LAN DHCP，避免接入局域网 `macvlan` 时与主路由冲突；root 密码默认为空。

## 构建方法

1. 将本仓库推送到你自己的 GitHub 仓库。
2. 打开仓库的 **Actions** → **Build OneCloud ImmortalWrt Docker Rootfs** → 点击 **Run workflow**。
3. 按需填写默认 `lan_ip` / `lan_gw`（默认 `192.168.1.250` / `192.168.1.1`），等待编译完成即可在 **Releases** 下载 `immortalwrt-onecloud-rootfs.tar.gz`，或直接从 **GHCR** 拉取镜像。

## 在玩客云 Armbian 上部署（Docker + macvlan）

> 请将下面命令中的 `192.168.1.0/24`、`192.168.1.1`、`192.168.1.250` 替换为你自己局域网的网段、主路由 IP 和容器 IP。

### 1. 开启网卡混杂模式并创建 macvlan 网络

```bash
ip link set eth0 promisc on

docker network create -d macvlan \
  --subnet=192.168.1.0/24 \
  --gateway=192.168.1.1 \
  -o parent=eth0 \
  macnet
```

### 2. 直接拉取 GHCR 镜像并启动容器（推荐）

> **首次使用提示**：第一次推送到 GHCR 后，如果包默认是私有的，去 GitHub 仓库右侧 **Packages → onecloud-immortalwrt → Package settings → Change visibility** 改为 **Public**，之后在 Armbian 上无需登录即可直接拉取。

```bash
docker run -d \
  --name immortalwrt \
  --restart always \
  --network macnet \
  --ip 192.168.1.250 \
  --privileged \
  ghcr.io/haoqianwei/onecloud-immortalwrt:latest
```

*（备用方式：如果不想用 GHCR，也可从 Releases 下载 `immortalwrt-onecloud-rootfs.tar.gz`，执行 `docker import immortalwrt-onecloud-rootfs.tar.gz onecloud-immortalwrt:25.12` 后再 `docker run ... onecloud-immortalwrt:25.12 /sbin/init`。）*

### 3. 访问与按需安装软件

- 浏览器访问 `http://192.168.1.250`（默认无密码，首次登录请设置密码）。
- 在 **系统 → 软件包**（或进入容器 `docker exec -it immortalwrt sh` 使用 `apk update && apk add ...`）按需安装你需要的插件。

### 4. 让混杂模式开机自启（Armbian 宿主机）

```bash
cat <<'EOF' > /etc/systemd/system/eth0-promisc.service
[Unit]
Description=Enable promiscuous mode on eth0 for Docker macvlan
After=network-online.target
Wants=network-online.target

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
