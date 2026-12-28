# Builds

这个仓库是 [godwit-email/godwit](https://github.com/godwit-email/godwit) 的 Linux Arch 构建镜像。

`sync-upstream.yml` 每天北京时间 00:00 检查一次上游有没有新的正式 release tag
（`vX.Y.Z`），没有就不动；有才把上游 tag 的源码树快照到 `main`，创建同名 tag，
触发 `godwit-build.yml` 构建 `x86_64` / `aarch64` 的 Arch 包并发布到 Release，
然后通知 MlfcRepo。

- 不跟上游 `main` 分支的日常提交，只跟正式 release tag。
- 只在发现新 tag 时构建，没有每日构建。
- 没有直接复制上游的 CI/release workflow；fork 只保留自己的同步与构建 workflow，
  避免向 `main` 推送时误触发上游发布流程。
- 构建命令为主流 Linux 交叉编译：`go tool mygo build -platform linux/amd64,linux/arm64`，
  Arch 包由 `scripts/package-arch.sh` 在 Ubuntu runner 上直接组装。
- 发布在 fork 仓库的 Release 下，包名形如
  `godwit-1.49.0-1-x86_64.pkg.tar.zst` 和 `godwit-1.49.0-1-aarch64.pkg.tar.zst`。
