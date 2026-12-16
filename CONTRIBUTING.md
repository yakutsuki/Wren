# 贡献指南

采用 GitHub Flow。从 `main` 创建 `001-xxx` 规格分支或 `feat/xxx` 功能分支，通过 PR 合入。团队在 GitHub 配置保护 `main`、禁止直推并要求 CI 通过。

## SDD 流程

1. 在 Issue 提交用户场景、问题与可观察的验收结果。
2. 用 [.specify/templates](.specify/templates/) 创建 `specs/NNN-xxx/spec.md`，列出 FR、AC、边界和审批状态。
3. 在 clarify 阶段记录问题与团队结论。团队确认规格后编写 `plan.md` 和 `tasks.md`，记录宪章合规、Crate 影响、验证与回退方案。
4. 经团队放行后按任务实现与验证，PR 链回规格、任务与证据。使用 `feat:`、`fix:`、`docs:`、`chore:` 等提交前缀，每次提交聚焦一项变更。
5. 运行 `./scripts/check.sh` 并写入 PR。普通功能 PR 在必需 CI 全绿后方可合并。修改下列路径的 PR 还必须经过团队互审。

- `.specify/memory/constitution.md`
- `docs/adr/**`
- 根 `Cargo.toml`
- `deny.toml`
- `.github/**`

对宪章或架构决策的变更须关联 ADR。团队 GitHub 身份确认后启用 [CODEOWNERS](.github/CODEOWNERS) 并配置所需审批。禁止提交个人路径、API Key、真实未发布书稿或由其生成的索引与日志。
