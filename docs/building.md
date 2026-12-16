# 构建和发布

## GitHub Actions

Fork 后启用 Actions，在 **Build OneCloud ImmortalWrt Docker Rootfs** 选择 **Run workflow**。首次验证可关闭 `publish`，从运行页下载 `rootfs` Artifact。每月 1 日 03:27 UTC 定时构建只生成 Artifact。

- `ref=latest` 从上游 Git 标签中选择版本号最大的正式 `v25.12.x`，排除候选版。也可以填写具体标签或分支，目标和补丁按 25.12 系列维护。
- `profile` 可选 `full`、`no-core` 或 `lite`。网络参数在容器首次启动时读取。
- 只有 `main` 上手动选择 `latest` 且开启 `publish` 才会发布到当前仓库的 Releases 和 GHCR。首次发布后检查 GitHub Packages 可见性。Fork 用户需要把 `.env` 中的 `IMAGE` 改为自己的包名。

## 本地构建

使用干净的 Ubuntu 24.04 x86_64 环境，普通用户运行下列命令。安装系统依赖时需要 sudo。每个配置使用独立干净的工作目录，避免旧产物混入。

```bash
scripts/install-deps.sh
scripts/prepare.sh latest
scripts/build.sh full
(cd out && sha256sum -c sha256sums.txt)
docker buildx build --load --platform linux/arm/v7 -t onecloud:local -f Dockerfile out/
```

准备阶段加入自定义目标和启动文件，移除官方未提供的 target 索引和 video feed。保留原有 6.12 内核配置、DTS 和补丁，实际容器使用宿主机内核。构建机需要连接上游源码、软件源和 GitHub Releases。完整配置按 GitHub Release API 返回的 SHA256 校验 mihomo 压缩包。

## 发布产物

| 文件 | 内容 |
|---|---|
| `immortalwrt-onecloud-rootfs.tar.gz` | ARMv7 文件系统 |
| `build-info.json` | 构建仓库和上游提交、配置、时间、OpenClash 版本和可选核心信息 |
| `config.txt` | 完整编译配置 |
| `packages.manifest` | 实际安装包清单 |
| `feeds.buildinfo` | feeds 来源和修订号 |
| `sha256sums.txt` | 其余文件的 SHA256 |

编译完成后检查归档、入口脚本、插件、核心架构和软件源。发布任务在独立 runner 上复核校验和、提交及镜像平台，创建草稿并推送镜像，全部推送成功后公开 Release。失败时检查残留草稿和已推送标签。

例如 `25.12.2-r12.1` 表示第 12 次工作流运行的第 1 次尝试。完整配置同时维护 `latest`、`25.12`、`25.12.2` 和 `sha-<短提交>`。其他配置添加 `-lite` 或 `-no-core` 后缀，并单独维护 `lite` 或 `no-core` 浮动标签。构建记录用于追溯，依赖的在线资源仍可能变化。

## 真机验收

1. 从 Artifact 导入 rootfs，检查 `/usr/bin/docker-entrypoint.sh`，在隔离的测试网启动。
2. 比较 Docker 分配地址与 `uci show network.lan`，确认默认路由、DNS 和掩码。测试至少一个非 /24 网段。
3. 从另一台设备访问 LuCI，确认客户端仍从主路由获得 DHCP 租约。检查 `apk update`。
4. 在 full 版执行 `/etc/openclash/core/clash_meta -v`，验证 OpenClash 启动和客户端连通性。重启确认初始化不重复覆盖设置。
5. 发布前确认第三方组件许可、版权声明和对应源码均可提供。
