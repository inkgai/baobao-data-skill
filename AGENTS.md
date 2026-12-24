# 项目开发规则（baobao-data-skill · Inkgai AI 研发舰队标准）

遇到不熟悉的功能，先调研同类成熟开源实现，再结合本项目架构落地。

## 公司统一工程与质量红线
1. **TOC 2.0 架构演进合规（加载 `toc-2.0-architect`）**：新功能与迁移统一遵循 `TOC_JWKS_URL` 离线验签、`/api/product/*` 路由契约、`instance_id` 多租户隔离与 `pnpm build:toc` 规范，严禁新建自建登录页与本地收银台。
2. **UI/UX 统一视觉规范（加载 `inkgai-shadcn-ui`）**：前端页面以 `inkgai-arch-demo` 的 `shadcn/ui` + Zinc 4px 栅格为准，并经 Figma MCP 精修定稿，严禁硬编码散落色值。
3. **主动监控报警强合规（加载 `inkgai-opc-monitor`）**：后端接入 `com.opc.arch:opc-monitor`（`@EnableOpcMonitor`），前端接入白屏/运行时/5xx 主动上报（带 `X-Trace-Id`），严禁静默吞错。
4. **本地 SSD 隔离开发**：所有 `worktree`、依赖安装与编译均在执行机本地 SSD（`~/inkopc/`）完成，严禁在 NAS SMB 挂载目录下跑构建；生产与测试环境配置统一查询 `00-指挥·配置中心(prod+test)`（`/Volumes/personal_folder/inkgai-project/inkgai-test-env`），严禁将明文密钥提交 Git。
5. **标准不确定先问质检专员**：查阅 `~/inkopc/inkgai-kb` 仍有疑问时，通过 Orca 向 `mini-m4-ctrl` 的 `standards-qa` 核对仲裁。
