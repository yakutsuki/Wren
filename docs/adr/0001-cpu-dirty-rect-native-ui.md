# ADR 0001 · 原生 CPU 局部脏区 UI

**状态** · Accepted。连续整章编辑修订随规格 PR 进入团队互审。

## 背景

首发 macOS arm64 面向长章审阅和中文连续编辑，同时给 Windows 保留编译通路。Tauri/Electron 依赖 WebView 或内嵌浏览器，偏离纯 Rust 原生路线。GPUI 的 Windows 中文 IME 与平台维护风险超出首版验证范围。

## 决策

以 [v2 桌面原型](../prototypes/wren-desktop-v2.html) 为交互评审基线。原生窗口使用融合标题栏、三栏同屏与 28px 底部状态栏。正文是一块约 4,000 字的可编辑纸面，右侧大纲与定稿核对随章节状态联动，作者界面采用日常用语。

借鉴 Winc/CPUI 的思路，由 `winit` 驱动事件，`taffy` 和 `cosmic-text` 完成布局、测量与排版，`tiny-skia` 重绘脏区，`softbuffer` 呈现。`ChapterEditor` 使用单章连续多段缓冲和视口行裁剪，支持自由光标、回车分段、退格合段和跨段选区。正文编辑聚焦时启用原生 IME，候选窗跟随光标，失焦清理预编辑态。选区几何用于高亮、浮条定位和原地改写对比。

限定为 [宪章](../../.specify/memory/constitution.md) 的 7 个原语：`FlexBox / SplitPane`、`ChapterEditor`、`InlineDiffPopover`、`OutlinePanel`、`TreeList`、`ActionControls`、`ModalSheet`。

## 后果与验证

团队负责连续文本的位置映射、跨段选区、IME 生命周期和脏区正确性。用 [M0 规格](../../specs/001-m0-native-ui-poc/spec.md) 验证编辑操作、双中文输入法、重绘时间、静止零绘制与 Windows 目标编译。自研路线未通过 M0 两周门禁时，仅替换 `wren-ui` 为 `Iced 0.14` 软渲染并复验。
