# Wren 项目宪章

## 一 · 纯 Rust 原生路线

底层及 UI 使用纯 Rust。禁止采用 Tauri、Electron、WebView 和 GPUI。

## 二 · CPU 局部脏区与 11 个桌面原语

由 `winit` 驱动事件，`taffy` 与 `cosmic-text` 完成布局和文字测量，`tiny-skia` 光栅化脏区，`softbuffer` 呈现。正文编辑聚焦时启用 `winit` 原生中文 IME，失焦清理未提交的预编辑态和输入法下划线。

`wren-ui` 限于以下 11 个桌面原语：

1. `FlexBox / SplitPane` · 融合标题栏、主空间分栏与 28px 底部状态栏。
2. `ActivityRail` · 最左 48px 图标栏，切换写作台、设定与资源库、关系图谱画布、文风与素材库、书库与设置。
3. `TabSplitWorkspace` · 单窗口多标签及一键左右分屏。独立多窗口延至产品 v2。
4. `ChapterEditor` · 约 4,000 字整章连续文本缓冲、自由光标、回车分段、退格合段、跨句跨段拖选与选区矩形、轻波浪下划线、中文 IME 跟随和局部脏区重绘。
5. `InlineDiffPopover` · 「AI 改写 / 润色 / 扩写 / 精简」选区浮条、原地红绿对比替换浮卡和波浪线轻提示气泡。
6. `OutlinePanel` · 写作台同屏大纲，支持起点切换、3,600–4,400 字估算、分段要点调字数与排序、断章悬念及防剧透视线预览。
7. `TreeList` · 按卷折叠的目录树、全书搜索高亮、跟随当前章的「本章出场」与定稿的「新设定核对」列表。
8. `PropertyTableForm` · 宽屏资产分类表格、详情表单、自定义字段增删和按章成长或流转履历。
9. `MediaGraphCanvas` · 可平移、滚轮缩放、拖拽节点及双击进档案的二维矢量关系图、可点选地标的山河地图和本地图片查看。
10. `ActionControls` · 极简按钮、标签页签、复选框及单行输入框。
11. `ModalSheet` · 百万字旧书两阶段导入与费用预估、新建作品与设置弹窗、历史版本浮卡。

五个空间共用一个原生窗口，通过标签和左右分屏保持正文与资料同屏。写作台右栏跟随当前正文标签或当前编辑分屏的章节，由目录、标签或证据链接导航，取消历史章节滑块。历史版本仍从独立浮卡查阅。

全书资产分为人物、人物关系图、境界/力量体系、能力/功法/技能、物品/法宝、势力/地点与地图、卷纲与伏笔、时间纪年与编年史，分类互链且均支持自定义字段。本地立绘、地图及器物图片原文件存单书目录 `assets/`，SQLite 保存书内相对路径及内容哈希。`ImageGeneratorProvider` 生图接口预留给产品 v2。

作者界面使用日常自然语言。内部工程与多 Agent 术语留在工程文档和开发诊断中。禁止扩展成通用 GUI 框架。M0 聚焦验证连续编辑底座，两周止损触发时使用 `Iced 0.14` 软渲染方案。

## 三 · 七个 Crate 与单向依赖

表中列出允许的仓内直接依赖。正常、开发、构建、可选和各目标平台的依赖均遵守此表。

| Crate | 允许的仓内依赖（省略 `wren-` 前缀） |
|---|---|
| `wren-domain` | 无 |
| `wren-storage` | domain |
| `wren-memory` | domain、storage |
| `wren-llm` | domain |
| `wren-agent` | domain、storage、memory、llm |
| `wren-ui` | domain |
| `wren-app` | domain、storage、memory、llm、agent、ui |

`wren-domain` 保持纯计算，禁止 IO、网络、异步运行时、数据库和 UI。存储、记忆、网关与编排不得直接或间接依赖 `wren-ui` 或 `wren-app`。新增依赖须在对应里程碑方案中论证。

## 四 · 单书原子提交与不可变历史

每书使用单个 `book.sqlite`（WAL、`synchronous=FULL`、单写入队列）。正文修订与正式状态变更必须同事务提交。回滚创建新的恢复提交并递增 `canon_epoch`，使旧提案失效。保留原始历史。

## 五 · 单章串行与信息盲盒

日常起点统一为作者锁定的节拍单，按章串行闭环。`Writer`、`Harmonizer`、`Rewriter` 的输入隔离未解锁章节与隐藏设定。发包前本地扫描序列化请求的哨兵词，命中即阻断。末节拍防提前收尾自动自愈至多一次。

## 六 · 质量、安全与隐私

非测试代码禁止裸 `.unwrap()` / `.expect()`，库层使用 `thiserror`，应用入口使用 `anyhow`。API Key 只保存在系统凭据库，例如 macOS Keychain。禁止向仓库提交真实未发表书稿、凭据、个人本机路径和私有工具标识。新增依赖遵循 `deny.toml`。

## 七 · 规格先行与团队治理

非平凡改动按 `spec.md → clarify → plan.md → tasks.md → implement → PR` 推进。团队确认需求后进入方案与任务，依约定人工门禁放行后进入实现。AI 可以整理证据和待决问题，人工门禁由团队审批。宪章或架构决策变更须提交 ADR，经团队互审 PR 合入。宪章、ADR、根 Cargo 清单、依赖策略与 GitHub 配置的审核范围见[贡献指南](../../CONTRIBUTING.md)。

Phase 0 仅交付仓库基础设施和可编译骨架。M0 放行前保持业务实现阶段边界。
