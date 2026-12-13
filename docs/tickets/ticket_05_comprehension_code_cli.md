# Ticket 05: Comprehension-Code CLI (`onboard` / `export` / `status`)

- **Status**: - **Status**: Done (Merged to `main`, scope locked)
- **Blocked by**: `02: Language-Scoped Profile Store & Incremental Diff`, `03: Pre-stage Policy Markdown Compiler`, `04: Post-stage RuboCop Config Compiler`
- **Reference**: `docs/project_specification.md` (§6), `docs/requirement_discovery.md` (ADR-003, ADR-005)

## Goal & Scope

引入 `Thor` 构建可执行命令行入口 `bin/comprehension-code`，组装前 4 个切片，提供端到端的终端交互问答、状态查询与一键双产物编译体验。

**Out of Scope**: 不引入其他编程语言题库、不自动修改用户的 `AGENTS.md` 或项目 `.rubocop.yml`。

## Behavioral Requirements & Acceptance Criteria

1. **`comprehension-code status`**:
   - 展示总题数、已选偏好数（`a`/`b`）、`no_preference` 数、待回答数（`pending`）、各维度进度以及当前档案与产物路径。
2. **`comprehension-code export [--with-examples] [--out-dir DIR]`**:
   - 调用 Ticket 03 与 Ticket 04 编译器生成 `ruby_implementation_policy.md` 与 `.rubocop_personal.yml`。
   - 默认 `minimal` 纯文字模式；传入 `--with-examples` 时附加 Good/Bad 代码示例。
   - 传入 `--out-dir DIR` 时将产物输出至指定目录。
   - 导出完成后打印清晰的挂载指引（`AGENTS.md` 引用路径与 `.rubocop.yml` 的 `inherit_from` 片段）。
3. **`comprehension-code onboard [--all] [--rule RULE_ID]`**:
   - 默认增量模式：仅提问 `ProfileStore#pending_rules(catalog:)`；若无待答题，友好提示已完成并给出 `--all` / `--rule` 提示。
   - `--all`：遍历全部 30 题重新作答。
   - `--rule RULE_ID`：单独重设指定规则（`RULE_ID` 不存在时友好报错退出）。
   - 交互展示：输出规则标题、Option A 与 Option B 的 `label` 及 `code` 对比；接受 `a`、`b`、`n`（`no_preference`）、`q`（保存并退出）；非法输入提示重新输入。
   - **即时落盘与断点续答**：每答完一题立刻调用 `store.save` 原子落盘，中途按 `q` 退出不丢进度。
   - **自动导出**：正常答完所有题目或完成 `--rule` 单题修改后，自动触发 `export` 并打印挂载指引。
4. **优雅错误处理**: 捕获 `ValidationError`、`ProfileError` 及 RuboCop 合并冲突异常，输出可读错误信息并以非零状态码退出，不直接打印裸 Stack Trace。
5. **Dogfooding 验收**: 完成后运行 `bin/comprehension-code onboard` 完成个人 30 题选择，并将生成的 `.rubocop_personal.yml` 接入本仓库替换 Ticket 01 时的过渡 `.rubocop.yml`，验证 `bundle exec rubocop` 与 `bundle exec rspec` 全绿。