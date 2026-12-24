# baobao-data-skill — PROJECT BRIEF

> 自动对齐 Inkopc 4 机研发舰队规范（路径统一：`~/inkopc/baobao-data-skill`）。涉及模块、表结构、接口或环境变量变更时请同步更新本文档。

## 1. 项目定位
- **仓库名**：`baobao-data-skill`
- **简介**：遇到不熟悉的功能，先调研同类成熟开源实现，再结合本项目架构落地。
- **远端地址**：`git@github.com:inkgai/baobao-data-skill.git`

## 2. 技术栈与目录概览
- **技术栈**：Agent Skills / Prompts
- **核心顶层目录**：`docs/`, `references/`, `scripts/`

## 3. 研发与测试基础环境规范
- **本地 SSD 工作区**：仅在 `~/inkopc/baobao-data-skill` 开发构建，严禁在 `/Volumes/personal_folder` SMB 盘跑构建/Worktree。
- **共享测试底座（NAS）**：测试与联调统一连接绿联 NAS（MySQL `test-mysql.inkopc.com:3306` / Redis `test-redis.inkopc.com:6380` / RocketMQ `test-mq.inkopc.com:9876`），严禁本机起数据库/缓存/MQ 容器；本地 Docker 仅用于 `docker buildx --platform linux/amd64` 镜像打包。
- **Git 规范**：禁止直推主干，使用 `feat/*`、`fix/*`、`chore/*` 或弹性节点 `wip/baobao-data-skill/<task>` 分支；遵守 Conventional Commits；严禁提交 `.env*`、密钥、`.bak` 或超过 `10 MB` 的大文件。
