# ADR 0001 · 原生 CPU 局部脏区 UI

**状态** · Accepted

## 背景

首发 macOS arm64 面向长章审阅和中文局部编辑，同时给 Windows 保留编译通路。Tauri/Electron 依赖 WebView 或内嵌浏览器，偏离纯 Rust 原生路线。GPUI 的 Windows 中文 IME 与平台维护风险超出首版验证范围。

## 决策

借鉴 Winc/CPUI 的思路，以 `winit` 驱动事件，`taffy` 和 `cosmic-text` 完成布局、测量与排版，`tiny-skia` 重绘脏区，`softbuffer` 呈现。只读正文用虚拟列表，仅单段落聚焦时启用原生 IME，失焦时收敛预编辑。

仅保留 `FlexBox / SplitPane`、`VirtualParagraphList`、`FocusedParagraphEditor`、`DiffParagraphCard`、`BeatCardBoard`、`TreeList`、`ActionControls`、`ModalSheet`。

## 后果与验证

团队负责文本排版、焦点和脏区正确性。用 [M0 规格](../../specs/001-m0-native-ui-poc/spec.md) 验证重绘时间、空闲绘制、中文 IME 与 Windows 目标编译。自研路线未通过 M0 两周门禁则切换到 `Iced 0.14` 软渲染，核心 Crate 保持 UI 无关。
