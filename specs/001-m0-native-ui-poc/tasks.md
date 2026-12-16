# 实施任务 · M0 原生 UI 原型与系统基准

- 依据 [已确认规格](spec.md)、[实施方案](plan.md)、[v1 基线 §7.1](../000-v1-baseline/spec.md)及 [v3.1 桌面原型](../../docs/prototypes/wren-desktop-v3.html)。2026-12-16 的确认覆盖规格与进入 plan/tasks。此次修订涉及[宪章](../../.specify/memory/constitution.md)与 [ADR 0001](../../docs/adr/0001-cpu-dirty-rect-native-ui.md)，合入 `main` 按[贡献指南](../../CONTRIBUTING.md)走团队互审 PR。

T001–T012 聚焦编辑器与原生渲染底座、百万字导入与 FTS5、平台基准和 SSE 取消。11 个桌面原语是产品边界，完整五空间、分屏和资产互跳由后续里程碑拆解。团队放行后按任务实施。

## 阶段一 · 前置工作

- [ ] T001 · 审核候选依赖与 CI 编译条件，固定跨验证线的数据及入口约定，实现纯领域统计和合成书类型。｜Crate / 路径：`Cargo.toml`、`Cargo.lock`、各依赖方 `crates/wren-*/Cargo.toml`、`.github/workflows/ci.yml`、`crates/wren-domain/src/`｜依赖：无｜追踪：FR-001 / AC-001、FR-002 / AC-002、FR-003 / AC-003、FR-004 / AC-004｜单测/验证预期：给定同一 seed 复现章段 ID 和字符统计，检查边界计数，运行 workspace 边界门禁并验证域零依赖、锁定图许可和 TLS features。验证 Ubuntu 选定桌面后端的系统依赖及 Windows/macOS 目标配置。
- [ ] T002 · 建立基准脚本、合成样书生成入口与夹具校验。｜Crate / 路径：`scripts/bench-m0.sh`、`crates/wren-app/src/`、`fixtures/`｜依赖：T001｜追踪：FR-002 / AC-002、FR-003 / AC-003｜单测/验证预期：固定种子生成 250–300 章、至少 100 万非空白中文字，校验固定别名与专名命中。以已知 20 项样本验证中位数和 P95 统计，失败样本有明确报告，生成样书存于忽略目录。

## 阶段二 · 实现与验证

四条验证线可并行推进。UI 为 T003–T005，导入检索为 T006，SSE 为 T007–T008，应用入口为 T009。T009 的应用壳和凭据后端可在约定固定后独立开发，最终集成以所列依赖为验收条件。

- [ ] T003 · 建立原生窗口事件循环、局部脏区帧缓冲及 `taffy` / `cosmic-text` 布局测量桥接。｜Crate / 路径：`crates/wren-ui/src/`｜依赖：T001｜追踪：FR-001 / AC-001｜单测/验证预期：`ControlFlow::Wait` 下无事件不绘制；矩形合并与裁剪覆盖缩放、窗口重建和无效缓冲；与全量渲染基准比对，无脏区外旧像素。
- [ ] T004 · 建立 `ChapterEditor` 约 4,000 字连续文本布局、视口行裁剪、滚动锚点、自由光标和跨段拖选。｜Crate / 路径：`crates/wren-ui/src/`｜依赖：T003｜追踪：FR-001 / AC-001、FR-002 / AC-002｜单测/验证预期：视口外排版行跳过绘制，宽度、文本或 DPI 变化时正确失效；选区按行高亮，包围盒换算到窗口坐标定位浮条，滚动后锚点和选区保持正确。采集脏区帧耗和滚动 FPS。
- [ ] T005 · 实现 `ChapterEditor` 回车分段、段首退格合段、粘贴、撤销重做与 `winit` 中文 IME 全生命周期。｜Crate / 路径：`crates/wren-ui/src/`｜依赖：T003、T004｜追踪：FR-001 / AC-001｜单测/验证预期：覆盖 Enabled、Preedit、Commit、Disabled，跨段选中后输入可正确替换选区。候选框在光标跨行、编辑、滚动及 DPI 变化时跟踪；失焦清除预编辑与 IME 下划线，提交不重复，撤销重做恢复正文和选区。
- [ ] T006 · 实现百万字导入、事务一致性、FTS5 trigram 及短别名回退。｜Crate / 路径：`crates/wren-storage/src/`、`crates/wren-storage/tests/`｜依赖：T001、T002｜追踪：FR-002 / AC-002｜单测/验证预期：检查 WAL、`synchronous=FULL` 和 tokenizer 可用；模拟导入写入失败后无部分章段或索引可见；校验跨卷和 2 字别名查询命中，保存 20 次热查询及总导入用时。
- [ ] T007 · 实现 `LlmStreamProvider` 三协议 SSE 适配与 `AttemptId`/取消令牌。｜Crate / 路径：`crates/wren-llm/src/`｜依赖：T001｜追踪：FR-004 / AC-004｜单测/验证预期：覆盖 OpenAI 兼容、Anthropic、Gemini 的跨块事件、终止和错误；取消即时关闭活动槽，重连激活新槽，旧分片和旧终止事件被丢弃。
- [ ] T008 · 用本地 Mock SSE 覆盖三协议各 10 次取消、断流和迟到隔离。｜Crate / 路径：`crates/wren-llm/tests/`｜依赖：T007｜追踪：FR-004 / AC-004｜单测/验证预期：以固定 seed 和同步点复现取消、断网重连、排队旧分片迟到；每次在 ≤100 ms 内停止追加，旧数据追加数为 0，捕获日志无假密钥、认证头和含密钥的 URL。
- [ ] T009 · 组装 M0 CLI/GUI 入口、首帧标记、Keychain 及脱敏日志。｜Crate / 路径：`crates/wren-app/src/`、`crates/wren-app/tests/`｜依赖：T002、T003、T006、T007｜追踪：FR-001 / AC-001、FR-002 / AC-002、FR-003 / AC-003、FR-004 / AC-004｜单测/验证预期：`--bench-first-frame` 只在首次呈现成功时写入首帧标记；macOS 测试条目可读写并清理；Windows/Linux 的凭据后端返回可辨识错误并通过编译，日志只含白名单字段。

## 阶段三 · 验收与校准

- [ ] T010 · 实测双中文输入法及两周 Go / No-Go。｜Crate / 路径：`crates/wren-ui/`、`specs/001-m0-native-ui-poc/`｜依赖：T004、T005、T009｜追踪：FR-001 / AC-001｜单测/验证预期：在约 4,000 字长章上，两种中文输入法各输入累计 5,000 字，覆盖选词、回车分段、退格合段、跨段拖选与选中输入、粘贴、撤销重做、滚动时候选框跟踪和失焦。采集 20 次热帧，核对 < 2 ms 和静止零绘制。团队第 2 周决策，触发回退时只替换 `wren-ui` 并复验方案所列项目。
- [ ] T011 · 实测百万字书库、macOS Release `.app` 及 Windows 编译预检。｜Crate / 路径：`crates/wren-storage/`、`crates/wren-ui/`、`crates/wren-app/`、`scripts/bench-m0.sh`、`.github/workflows/ci.yml`｜依赖：T002、T004、T006、T009、T010｜追踪：FR-002 / AC-002、FR-003 / AC-003｜单测/验证预期：导入加建索引 ≤ 10 秒并记录离 ≤ 5 秒期望值的差距；验证 60 FPS、20 次热检索与短别名结果，采集产物字节数、20 次首帧与两组 RSS，完成 `x86_64-pc-windows-msvc` 本地及 CI 预检并保留日志。
- [ ] T012 · 汇总验证证据并提出 M4 正式红线校准。｜Crate / 路径：`specs/001-m0-native-ui-poc/benchmark-report.md`｜依赖：T008、T010、T011｜追踪：FR-001 / AC-001、FR-002 / AC-002、FR-003 / AC-003、FR-004 / AC-004｜单测/验证预期：逐项给出数据来源、硬件和工具链、样本顺序、原始值、统计、门禁结果及重跑方法。将三协议证据、回退决定和平台验证关联到对应 AC，经团队评审校准 M4 红线。
