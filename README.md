# Wren

Wren 是面向百万字日更连载的纯 Rust 原生桌面写作工作台。作者锁定单章节拍并审阅整章草稿，多 Agent 负责逐节拍执笔和局部返工。项目首发目标为 macOS 14+ Apple Silicon。

当前为 Phase 0 工程底座。产品行为与后续里程碑见 [v1 基线](specs/000-v1-baseline/spec.md)。首项技术验证见 [M0 规格草案](specs/001-m0-native-ui-poc/spec.md)。

[协同创作与长篇连载需求草案](specs/002-collaborative-writing/spec.md) 涵盖资深主编协作、长篇规划、作者记忆与多创作身份，待团队评审。

## 工作区

| Crate | 职责 |
|---|---|
| `wren-domain` | 纯领域模型与算法 |
| `wren-storage` | 单书持久化与原子提交 |
| `wren-memory` | 三层记忆检索与状态投影 |
| `wren-llm` | BYOK 协议网关 |
| `wren-agent` | 单章工作流与质量护栏 |
| `wren-ui` | 原生审阅与编辑界面 |
| `wren-app` | 桌面入口与组装 |

## 本地开发

安装 Rust stable（最低 1.85，包含 `rustfmt`、`clippy`）、Bash 和 Python 3.8+。`cargo-deny` 可选。Windows 上运行 Bash 门禁可使用 Git Bash，原生终端可直接运行 Cargo 命令。

```sh
cargo build --workspace
cargo run -p wren-app
./scripts/check.sh
```

## 贡献与许可证

从[宪章](.specify/memory/constitution.md)、[贡献指南](CONTRIBUTING.md)和 [ADR](docs/adr/README.md) 开始。按 `spec → clarify → plan → tasks → implement → PR` 推进。SDD 产物使用仓内 Markdown。

以 [Apache-2.0](LICENSE) 发布。
