# 变更记录

## 未发布

- 首次启动读取 Docker 的 IPv4 地址、前缀和网关，支持环境变量覆盖。保留 root 空密码。
- 根据名称定位 LAN 防火墙区域，保留上游 SYN flood 设置，初始化失败时记录日志并允许重试。
- 排除无效的 target 和 video 软件源，新增 Compose、宿主机检查和部署排查说明。
- 提供 full、no-core 和 lite 配置，分离编译和发布，增加 PR 检查、构建缓存、组件清单和校验和。
- 新版离线导入时使用 `/usr/bin/docker-entrypoint.sh` 启动。旧版的编译时 LAN 参数不再使用。
