# Wren 项目宪章

## 一 · 纯 Rust 原生路线

底层及 UI 使用纯 Rust。禁止采用 Tauri、Electron、WebView 和 GPUI。

## 二 · CPU 局部脏区与 7 个 UI 原语

由 `winit` 驱动事件，`taffy` 与 `cosmic-text` 完成布局和文字测量，`tiny-skia` 光栅化脏区，`softbuffer` 呈现。正文编辑聚焦时启用 `winit` 原生中文 IME，失焦清理未提交的预编辑态和输入法下划线。

`wren-ui` 限于以下 7 个产品原语：

1. `FlexBox / SplitPane` · 融合标题栏、三栏同屏分栏与 28px 底部状态栏。
2. `ChapterEditor` · 约 4,000 字整章连续文本缓冲、自由光标、回车分段、退格合段、跨句跨段拖选和选区矩形、轻波浪下划线、中文 IME 跟随及局部脏区重绘。
3. `InlineDiffPopover` · 选区浮条提供「AI 改写 / 润色 / 扩写 / 精简」，原地红绿对比浮卡支持确认替换，波浪线可查看轻提示气泡。
4. `OutlinePanel` · 右侧同屏大纲，支持切换写作起点、3,600–4,400 字容量条、分段要点字数与顺序、断章悬念与防剧透视线预览。
5. `TreeList` · 左栏卷章目录与全书搜索高亮列表，右栏人物与设定及定稿新设定核对列表。
6. `ActionControls` · 极简按钮、标签页签、复选框、历史时间轴滑块和单行输入框。
7. `ModalSheet` · 百万字旧书两阶段导入与费用预估、新建作品与设置弹窗、历史版本浮卡。

作者界面使用日常自然语言描述状态和操作，例如「本章大纲」「从断点继续写」「核对设定并定稿」。内部工程与多 Agent 术语留在工程文档和开发诊断中。禁止扩展成通用 GUI 框架或引入重型 UI 依赖。M0 两周止损触发时使用 `Iced 0.14` 软渲染方案。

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
