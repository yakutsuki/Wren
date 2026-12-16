# Wren 协作入口

开始前读取[宪章](.specify/memory/constitution.md)、目标 `specs/NNN-*/` 中已有的规格和审批记录，以及[相关 ADR](docs/adr/README.md)。

- 非平凡改动按 `spec → clarify → plan → tasks → implement → PR` 推进；团队人工审批是进入对应阶段的依据。
- 遵守七个 Crate 的单向依赖表。领域逻辑保持纯计算，存储、记忆、网关和编排与 UI 解耦。
- 非测试代码禁止裸 `.unwrap()` / `.expect()`。按宪章约定处理库层和应用入口错误。
- 禁止提交私人书稿、API Key、个人本机路径及私有工具称呼。用合成样本复现。
- Phase 0 范围为仓库底座与骨架。M0 规格草案通过团队审阅后进入 plan/tasks。
- 提交 PR 前运行 `./scripts/check.sh` 并附结果。核心治理路径依[贡献指南](CONTRIBUTING.md)走团队互审。
