# OneCloud ImmortalWrt

[![CI](https://github.com/haoqianwei/onecloud-immortalwrt/actions/workflows/ci.yml/badge.svg)](https://github.com/haoqianwei/onecloud-immortalwrt/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/haoqianwei/onecloud-immortalwrt)](https://github.com/haoqianwei/onecloud-immortalwrt/releases)
[![GHCR](https://img.shields.io/badge/GHCR-linux%2Farm%2Fv7-blue)](https://github.com/haoqianwei/onecloud-immortalwrt/pkgs/container/onecloud-immortalwrt)
[![License](https://img.shields.io/badge/license-GPL--2.0--only-green)](LICENSE)

给玩客云 WS1608（Amlogic S805）使用的 ImmortalWrt 25.12 Docker 旁路由镜像。基于上游稳定版源码，使用自定义 `amlogic/meson8b` 目标，保留 LuCI 和简体中文界面。内核由 Armbian 宿主机提供。

> **先确认镜像版本。** 下文适用于带 `build-info.json` 且发布说明明确支持自动识别网络的版本。发布前可按[构建指南](docs/building.md)自行生成。旧版使用编译时写入的静态地址，修改 Docker IP 不会同步修改 UCI。请按[对应 Release](https://github.com/haoqianwei/onecloud-immortalwrt/releases) 的 IP、网关和预装清单部署。

## 快速开始

需要 ARMv7 Armbian、Docker Engine、Compose 插件和支持 macvlan 的有线网口。准备一个与主路由同网段、未被占用且在 DHCP 分配池外的 IP。

**默认 root 空密码，容器使用特权模式。** 仅在可信局域网启动，首次登录后请设置密码，不要将管理端口暴露到公网。

```bash
git clone https://github.com/haoqianwei/onecloud-immortalwrt.git
cd onecloud-immortalwrt
cp .env.example .env
nano .env
```

按自己的网络修改 `.env`。例如主路由是 `192.168.2.1/24` 时，可按下表填写。

| 变量 | 示例 | 含义 |
|---|---|---|
| `PARENT_INTERFACE` | `eth0` | 宿主机有线网口 |
| `SUBNET` | `192.168.2.0/24` | 局域网网段 |
| `GATEWAY` | `192.168.2.1` | 主路由和默认 DNS |
| `CONTAINER_IP` | `192.168.2.250` | 分给旁路由的独立地址 |
| `IMAGE_TAG` | `latest` | 建议先检查对应 Release，也可填固定版本号 |

```bash
./scripts/check-host.sh eth0
sudo ip link set eth0 promisc on
docker compose config --quiet
docker compose up -d
docker compose ps
```

从**另一台局域网设备**打开 `http://192.168.2.250`，地址替换为实际的 `CONTAINER_IP`。完整镜像可在「服务 → OpenClash」添加订阅并启动。先选一台客户端，把网关和 DNS 改为旁路由 IP 验证，其他设备继续使用主路由。

```mermaid
flowchart LR
    Client[指定客户端] --> Side[玩客云 macvlan 旁路由]
    Side --> Main[主路由]
    Other[其他客户端] --> Main
    Main --> Internet[互联网]
```

## 镜像选择

| 构建配置 | GHCR 标签 | 预装内容 |
|---|---|---|
| `full` | `latest` | LuCI、OpenClash、mihomo ARMv7 |
| `no-core` | `no-core` | LuCI、OpenClash，自行准备核心 |
| `lite` | `lite` | LuCI，不含 OpenClash 和核心 |

每种标签需单独构建发布。实际可用版本见 [GHCR](https://github.com/haoqianwei/onecloud-immortalwrt/pkgs/container/onecloud-immortalwrt)。首次启动读取容器 `eth0` 的 IPv4 地址、前缀和默认网关，关闭 LAN DHCP、RA、流卸载和 FullCone，开启 LAN 地址伪装。通用软件包架构为 `arm_cortex-a5_vfpv4`。

## 更多说明

- [Docker CLI、离线导入、内核模块和网络排查](docs/networking.md)
- [自行编译、版本规则和发布校验](docs/building.md)
- [变更记录](CHANGELOG.md) · [参与贡献](CONTRIBUTING.md) · [安全反馈](SECURITY.md)

## 许可与致谢

本仓库自有代码采用 [GPL-2.0-only](LICENSE)。感谢 ImmortalWrt、OpenWrt、OpenClash、MetaCubeX 和玩客云社区。第三方组件和设备树的署名、源码及许可说明见 [NOTICE](NOTICE)。
