# ADR 0001 · 原生 CPU 局部脏区 UI

**状态** · Accepted。桌面 v3.1 修订随规格 PR 进入团队互审。

## 背景

首发 macOS arm64 面向长章审阅和中文连续编辑，同时给 Windows 保留编译通路。Tauri/Electron 依赖 WebView 或内嵌浏览器，偏离纯 Rust 原生路线。GPUI 的 Windows 中文 IME 与平台维护风险超出首版验证范围。

## 决策

以 [v3.1 专业桌面 IDE 原型](../prototypes/wren-desktop-v3.html) 为交互评审基线。单窗口以 48px 主栏切换五个空间，支持多标签和左右分屏，底部状态栏 28px。约 4,000 字的连续正文可和参考资产并列，写作台右栏自动跟随当前编辑章。目录按卷折叠，定稿核对在当前章内联动。

借鉴 Winc/CPUI 的思路，由 `winit` 驱动事件，`taffy` 和 `cosmic-text` 完成布局、测量与排版，`tiny-skia` 重绘脏区，`softbuffer` 呈现。`ChapterEditor` 使用单章连续多段缓冲和视口行裁剪，支持自由光标、回车分段、退格合段和跨段选区。正文编辑聚焦时启用原生 IME，候选窗跟随光标，失焦清理预编辑态。选区几何用于高亮、浮条定位和原地改写对比。

限定为[宪章](../../.specify/memory/constitution.md)中的 11 个桌面原语：`FlexBox / SplitPane`、`ActivityRail`、`TabSplitWorkspace`、`ChapterEditor`、`InlineDiffPopover`、`OutlinePanel`、`TreeList`、`PropertyTableForm`、`MediaGraphCanvas`、`ActionControls`、`ModalSheet`。

关系图与地图使用 `tiny-skia` 将二维矢量几何光栅化到受影响区域。画布使用同一视图变换处理绘制与命中，支持平移、滚轮缩放、拖拽节点及双击打开人物档案。`image` 为后续资源浏览阶段的本地栅格解码候选，渲染时只提供像素和元数据。原图留在书内 `assets/`，数据库以相对路径和内容哈希定位。`wren-app` 负责组装与资产读取，核心业务 Crate 保持 UI 无关。

## 后果与验证

团队负责连续文本的位置映射、跨段选区、IME 生命周期和脏区正确性。用 [M0 规格](../../specs/001-m0-native-ui-poc/spec.md) 验证编辑操作、双中文输入法、重绘时间、静止零绘制与 Windows 目标编译。自研路线未通过 M0 两周门禁时，仅替换 `wren-ui` 为 `Iced 0.14` 软渲染并复验。
