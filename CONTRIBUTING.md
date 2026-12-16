# 参与贡献

项目面向玩客云 WS1608 的 Docker 旁路由。新增预装包时请说明用途、体积变化和对 ARMv7 的影响。

1. 从 main 创建分支，每个 PR 聚焦一个问题。
2. 在仓库根目录运行下面的检查。依赖 Bash、jq、sha256sum、ShellCheck、actionlint 和 Docker Compose。
3. 修改构建或网络逻辑时，补充对应测试，并按[构建指南](docs/building.md)记录已验证的设备和未验证项。
4. 引入外部代码或补丁时注明作者、来源链接、版本和许可，保留版权声明。

```sh
shellcheck scripts/*.sh tests/*.sh files/usr/bin/* files/etc/uci-defaults/*
actionlint
docker compose --env-file .env.example config --quiet
tests/test-init.sh
tests/test-rootfs.sh
tests/test-release.sh
```

问题报告请使用 Issue 模板，敏感问题参见 [SECURITY.md](SECURITY.md)。
