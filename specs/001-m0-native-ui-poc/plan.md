# 实施方案 · M0 原生 UI 原型与系统基准

- 规格及评审记录 · [M0 规格](spec.md)于 2026-12-16 确认。[v1 基线 §7.1](../000-v1-baseline/spec.md)规定验证范围，方案评审和实现放行由团队记录。
- 本次交付范围 · 归档 [v3.1 专业桌面 IDE 原型](../../docs/prototypes/wren-desktop-v3.html)，同步规格、方案与任务。合入 `main` 时，本分支对 [.specify/memory/constitution.md](../../.specify/memory/constitution.md) 和 [ADR 0001](../../docs/adr/0001-cpu-dirty-rect-native-ui.md) 的修订须按 [CONTRIBUTING.md](../../CONTRIBUTING.md) 走团队互审 PR。实现阶段按[任务清单](tasks.md)推进。

## 宪章合规

- [x] **原生路线、UI 原语与 IME 边界** · 依 [ADR 0001](../../docs/adr/0001-cpu-dirty-rect-native-ui.md)使用纯 Rust 原生 CPU 渲染。产品边界为 `FlexBox / SplitPane`、`ActivityRail`、`TabSplitWorkspace`、`ChapterEditor`、`InlineDiffPopover`、`OutlinePanel`、`TreeList`、`PropertyTableForm`、`MediaGraphCanvas`、`ActionControls`、`ModalSheet` 共 11 个桌面原语。M0 仅验证最小窗口布局、约 4,000 字连续整章编辑、选区浮条定位及 CPU 脏区。正文编辑聚焦时启用中文 IME。作者界面用自然语言。
- [x] **Crate 依赖方向与外部依赖准入** · 遵循[宪章](../../.specify/memory/constitution.md)七 Crate 单向表。`wren-domain` 保持纯计算及零外部依赖，含开发、构建、可选和平台依赖。`wren-ui` 只依赖 `wren-domain` 作为仓内依赖。全工作区自有源码继承 `unsafe_code = "forbid"`，零破例。第三方包走锁定版本、许可、安全及平台准入。
- [x] **提交与回滚约束** · 按 [ADR 0002](../../docs/adr/0002-sqlite-atomic-canon-commits.md)使用每书单独 `book.sqlite`、WAL、`synchronous=FULL` 与单写入队列。导入批次与索引原子可见。在 M1 落地正式 canon 提交与回滚，保留不可变历史和 `canon_epoch` 协议。
- [x] **单章串行、信息隔离与重试上限** · 按 [ADR 0003](../../docs/adr/0003-single-chapter-serial-and-information-blinding.md)保持单章串行、未来内容隔离、发包前本地哨兵检测和末节拍最多一次自动自愈。M0 流式验证使用合成输入，验证显式取消、断流和尝试号隔离。正式编排的实现与验证归后续里程碑。
- [x] **错误处理、凭据与书稿隐私** · 库用 `thiserror`，入口用 `anyhow`，非测试代码禁止裸 `.unwrap()` / `.expect()`。真实 API Key 仅从系统凭据库取用，测试夹具使用合成文本及假凭据，测量产物和诊断证据经脱敏。
- [x] **人工审批与 ADR** · 规格已确认并进入 plan/tasks。团队审批后启动实现，记录两周 Go / No-Go。宪章、ADR、根清单、许可策略与 CI 的实际调整须团队互审。

## 技术方案与 Crate 影响

### FR-001 · ChapterEditor 连续整章编辑、CPU 局部重绘与中文 IME

- `crates/wren-ui/` 使用 `winit` 的 `ControlFlow::Wait`，窗口只在滚动、编辑、尺寸或缩放变化等事件使内容失效时请求重绘。禁止忙轮询。把旧、新布局矩形及光标和下划线变化合并为物理像素脏区并裁剪到视口。用 `tiny-skia` 光栅化，再交 `softbuffer` 呈现。发生表面重建、缩放变化或缓冲内容失效时执行正确性修复，并单独记录全量帧。用替换缓冲和跨帧滚动用例检查旧像素残留。
- `ChapterEditor` 以 `cosmic-text` 多段缓冲与编辑器维护统一正文和光标，用 `taffy` 计算视口。缓存文本版本、宽度、字体和 DPI 对应的排版，只绘制当前视口内的行。重排通过段落和行位置保持滚动锚点；段首退格与回车可原子合段或分段。以选区的文档起止位置映射到各排版行矩形，转换为裁剪后的窗口坐标用于高亮，合并可见矩形的包围盒用于定位 `InlineDiffPopover` 浮条。滚动、文本修改或 DPI 变化时同步重算几何，将旧、新高亮和浮条区域计入脏区。全量改写、定稿联动、五空间、多标签分屏和八类资产参照 v3.1 原型，在后续里程碑实施。重绘计时覆盖失效处理到提交呈现，并记录帧间隔计算滚动 FPS。
- 仅在 `ChapterEditor` 正文编辑聚焦时启用 IME。处理 `WindowEvent::Ime(Enabled/Preedit/Commit/Disabled)`，隔离预编辑与已提交正文。在跨行光标移动、编辑、滚动或 DPI 变化时实时从排版位置换算窗口坐标并调用 `set_ime_cursor_area`。分段、合段、粘贴及跨段选中输入的提交纳入撤销/重做。失焦或禁用时清理未上屏预编辑与 IME 下划线，验证提交仅写入一次，已关闭会话的迟到事件被丢弃。

### FR-002 · 百万字本地导入及检索

- `crates/wren-domain/` 定义纯数据的合成书参数、章和段落标识、样本统计与纯确定性种子算法，保持无 IO。用固定种子输出 250–300 章、至少 100 万非空白中文字，另外植入跨卷的专名、人物多别名和 2 字别名。单独统计汉字、非空白字符和章数，生成已知查询命中的校验清单。
- `crates/wren-storage/` 在导入入口用 `regex` 分章，按卷、章和段落稳定 ID 入库。通过 `rusqlite` 的 `bundled` 特性固定 SQLite 来源，启动时实际创建临时 FTS5 trigram 表验证 tokenizer 能力。每书 `book.sqlite` 使用单写入队列及 WAL + `synchronous=FULL`。用原子导入事务写入章段和 trigram 索引，成功提交后在读连接检查可查询；失败回滚整批。
- 对至少 3 字的普通文本查询使用 trigram；对 2 字短人名先查带索引的精确别名表，回退到限制章卷及可见范围的参数化 `instr` 子串检索。无匹配时返回空集。两条路径使用一致的结果范围和稳定排序。20 次预定义热查询必须包含跨卷专名及 2 字别名两类路径，记录逐次延迟、命中与使用的路径，并分别列出两类结果的明细。导入计时从本地解析起，到提交成功且索引可查询止，另在应用打开书库后采集 RSS。

### FR-003 · macOS 基准与跨平台预检

- `crates/wren-app/` 组装 UI、导入和流式原型。由应用入口配置凭据和日志，`wren-ui` 通过仓内原生入口及 `wren-domain` 共享数据接收合成章节和状态快照。`scripts/bench-m0.sh` 使用 macOS arm64 Release 构建生成测试用 `.app`，记录产物字节数。以 `--bench-first-frame` 报告启动到首次成功呈现的时间。脚本每次启动独立进程，分别采集 20 次冷启动首帧、空闲 RSS 和打开百万字书库后的 RSS，记录内存采样时机和统计数据。空闲和打开书库的 RSS 使用同一测量方式与固定稳定等待窗口。
- 凭据接口在 `wren-app` 组装层以安全 trait 封装。macOS 以 `#[cfg(target_os = "macos")]` 和目标限定的 `security-framework` 后端读写 Keychain。Windows/Linux 提供明确返回凭据存储不可用的后端，Mock 仅注入测试假值。真实密钥仅经内存传给流式网关。日志采用字段白名单，避免请求体、认证头、密钥和含认证参数的 URL。
- 在 [CI](../../.github/workflows/ci.yml) 的 `windows-latest` 原生执行 `cargo check -p wren-ui --target x86_64-pc-windows-msvc` 和 `cargo check --workspace --all-targets --target x86_64-pc-windows-msvc`，同时保留工作区测试。本地 Windows 开发机用 `rustup target add x86_64-pc-windows-msvc` 安装目标后运行同样预检命令。Ubuntu 原生运行工作区编译、Clippy 和纯逻辑测试。两端检查均覆盖非 macOS 后端的编译边界。

### FR-004 · BYOK 三协议 SSE 与取消隔离

- `crates/wren-llm/` 用 `LlmStreamProvider` trait 统一发起流式请求的入口，按各协议适配 OpenAI 兼容、Anthropic Messages 和 Gemini SSE 的事件及结束、错误语义。使用 `reqwest 0.12` 关闭默认特性，仅启用 `rustls-tls`、`stream` 和 JSON 所需特性，禁用 OpenSSL 后端。以 `tokio` 和 `tokio-util::sync::CancellationToken` 并行等待网络事件和取消信号，SSE 解码覆盖跨块、跨行和 UTF-8 边界。
- 每次请求生成独立 `AttemptId`。取消先使活动槽失效并触发令牌，再终止读取；重连创立新槽。网络分片出队后和草稿追加前均核对当前槽，丢弃旧分片及旧终止事件。取消时从用户事件计时到禁止渲染追加，也记录读流退出时刻。切换允许重试的状态由调用方显式确认。
- `wren-llm` 集成测试使用 loopback Mock SSE。每个协议按固定随机种子选择 10 个取消点，复现断网重连和旧响应迟到。测试同步点确保各场景实际出现待处理旧分片，断言每次 ≤100 ms 停止追加、旧数据追加数为 0。断言捕获的应用和网关日志没有假密钥原文、认证头或含密钥的 URL；macOS 用可清理的测试条目独立验证 Keychain 读写。三家真实接口只用已获授权凭据做手工冒烟，以合成请求验证协议互通。

### 拟准入依赖与 Linux 检查

表中版本为 M0 候选，最终解析版本在实现阶段 T001 锁定。资产浏览用的 `image` 属于后续阶段候选，本里程碑保持原依赖准入范围。SPDX 列记录候选包清单，`OR` 表示可选许可。直接依赖随用途进入对应 Crate，传递依赖由[许可策略](../../deny.toml)对实际锁定的图统一检查。

| Crate | 候选版本 | SPDX | 归属与用途 |
|---|---|---|---|
| `winit` | 0.30.12 | Apache-2.0 | UI · 窗口、事件与 IME |
| `softbuffer` | 0.4.6 | MIT OR Apache-2.0 | UI · CPU 帧缓冲 |
| `tiny-skia` | 0.11.4 | BSD-3-Clause | UI · 软件光栅化 |
| `taffy` | 0.7.7 | MIT | UI · 段落容器布局 |
| `cosmic-text` | 0.14.2 | MIT OR Apache-2.0 | UI · 文字排版及测量 |
| `regex` | 1.12.4 | MIT OR Apache-2.0 | storage · 章标题切分 |
| `rusqlite` | 0.32.1 | MIT | storage · bundled SQLite 与 FTS5 |
| `security-framework` | 3.7.0 | MIT OR Apache-2.0 | app · 仅 macOS Keychain |
| `anyhow` | 1.0.104 | MIT OR Apache-2.0 | app · 入口错误上下文 |
| `thiserror` | 2.0.19 | MIT OR Apache-2.0 | UI、storage、LLM · 库错误类型 |
| `reqwest` | 0.12.28 | MIT OR Apache-2.0 | LLM · Rustls HTTP 客户端 |
| `tokio` | 1.53.0 | MIT | LLM · 异步 IO、定时及 Mock 服务 |
| `tokio-util` | 0.7.18 | MIT | LLM · 取消令牌 |
| `eventsource-stream` | 0.2.3 | MIT OR Apache-2.0 | LLM · SSE 分帧 |
| `futures-util` | 0.3.31 | MIT OR Apache-2.0 | LLM · 为解码流提供 Stream 扩展 |
| `serde` / `serde_json` | 1.0.229 / 1.0.151 | MIT OR Apache-2.0（两者） | LLM · 协议数据结构和 JSON |
| `iced` | 0.14.0 | MIT | 仅 UI 两周止损回退 · tiny-skia 软件渲染 |

- 白名单为 Apache-2.0、MIT、BSD-2-Clause、BSD-3-Clause、ISC、Unicode-3.0、Zlib。在锁定图上按各平台核对传递依赖、许可及 advisory，并使用 `cargo tree -e features` 核对 TLS 供应链和选定 feature。若出现白名单外许可、OpenSSL 或超出当前编译器范围的候选，先改选版本或 feature，再重新跑[门禁](../../scripts/check.sh)。当前 workspace 基线声明 Rust 1.85；`Iced 0.14.0` 回退要求 Rust 1.88+，T001 验证回退工具链，触发时记录整个回退构建的实际最低 Rust 并交团队确认。
- `ubuntu-latest` 为 Linux 桌面候选启用明确的后端特性，默认把 X11 作为编译基线。T001 用 `pkg-config` 检查 X11、XCB、xkbcommon 库及头文件，按所选 features 在 CI 补齐 `libx11-dev`、`libxcb1-dev`、`libxkbcommon-dev`、`libxkbcommon-x11-dev` 与实际链接的扩展头。若启用 Wayland，再检查 `libwayland-dev` 和协议资源。Ubuntu 的无显示器 Job 执行编译及 headless 测试；图形冒烟需要显示环境或 Xvfb；macOS IME 与发布指标在真实目标机器测量。

## 数据与契约

| 边界 | 输入与输出 | 失败语义与兼容性 |
|---|---|---|
| UI 与入口 | 合成章节快照、视口、文档位置与选区、编辑会话和帧统计。约定原生入口及共享领域 DTO。 | 无效焦点或窗口不可呈现时清理会话并返回类型化错误。自研与 Iced 后端沿用同一程序入口及基准触发条件。 |
| 导入与检索 | 种子及章数、UTF-8 样书、章段和别名清单；书库及受限范围的命中结果 | 临时试验库带本地 schema 版本，格式变化时可从固定种子重建。遇到拆章错误、缺少 FTS5 或写入失败则回滚并记录脱敏阶段 |
| 流式事件 | 合成输入、协议、活动 `AttemptId`；文本、终止或类型化错误 | 断流事件和迟到数据按尝试号隔离，取消使旧槽立刻失效；不把错误体和凭据写入日志 |
| 基准证据 | 种子、样本计数、硬件、OS、构建目标、采样窗口、原始时长或字节数 | 标注启动条件、采样失败和无效样本原因；报告用仓内相对标识引用合成数据和构建产物 |

## 风险与验证计划

- **AC-001 · 帧耗、焦点与硬止损。** 在同一台 macOS arm64 机器使用系统简体拼音和一种常用第三方中文 IME，分别累计输入 5,000 字，覆盖回车分段、退格合段、跨段拖选并输入、候选跟随、粘贴、撤销重做和失焦。用 20 个连续热样本报告单帧脏区重绘的中位数和 P95，按 P95 核对 < 2 ms，确认静止零绘制并记录 CPU 采样。M0 启动第 2 周团队评估。AC-001 任一项未达标即执行 No-Go，关闭自研后端并仅替换 `crates/wren-ui` 为 `Iced 0.14` 的 `tiny-skia` 软渲染，保持入口和 DTO，其余六个 Crate 零改动。复验 AC-001、受影响的滚动/首帧/Windows 编译及 UI 侧取消显示，再由团队评审。
- **AC-002 · 导入时间与查询正确性。** 在 M 系列 Mac 上用独立试验数据库计时，从解析到已提交并成功读索引总用时 ≤ 10 秒，争取 ≤ 5 秒。保存实际值。滚动测试设定 60 Hz 和固定轨迹，保存帧间隔与 FPS。连续 20 次热查询记录命中与耗时，按 P95 对照 ≤100 ms 的目标并提交校准，同时记录 RSS。
- **AC-003 · 测量可重现与平台边界。** 对首帧先热身以预热文件缓存，再启动 20 个独立进程测量每次冷启动；同时保存 `.app` 字节数和两组各 20 次 RSS。记录 Windows runner 和本地预检编译证据，以及 Ubuntu 编译日志。
- **AC-004 · 流事件、超时与日志。** 对 3 个协议分别执行 10 次 seeded 取消，并覆盖断网、重连和旧数据迟到。逐次保存取消延迟和零旧数据断言，提交 macOS Keychain 与日志安全验证证据。
- **统计及报告。** 冷启动、脏区单帧、FTS5 检索均连续采集 20 次热数据。中位数取排序后第 10、11 个样本的均值，P95 用最近秩法取第 19 个样本。保存采样顺序和原始数据到本目录计划交付的 `benchmark-report.md`，由团队据实测校准 M4 红线。
