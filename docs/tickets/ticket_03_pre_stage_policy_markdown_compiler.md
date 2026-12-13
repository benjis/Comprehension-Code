# Ticket 03: Pre-stage Policy Markdown Compiler

- **Status**: Done (Merged to `main`, scope locked)
- **Blocked by**: `01: Rule Catalog Loader`, `02: Language-Scoped Profile Store & Incremental Diff`
- **Reference**: `docs/project_specification.md` (§3, §5.1), `docs/requirement_discovery.md` (ADR-003, ADR-005)

## Goal & Scope

实现语言无关的 Pre-stage Policy 编译器，消费 `RuleCatalog` 与 `ProfileStore`，确定性地编译生成 `<language>_implementation_policy.md`（例如 `ruby_implementation_policy.md`），为 AI Coding Agent 提供极简、低 Token 占用的个人编码指导。

**Out of Scope**: 不生成 `.rubocop_personal.yml`（Ticket 04）、不做 CLI 参数解析（Ticket 05）、绝不修改用户手写的 `AGENTS.md`。

## Behavioral Requirements & Acceptance Criteria

1. **输出路径与原子写入**: 默认写入 `<base_dir>/<language>_implementation_policy.md`（支持自定义输出目录），自动创建缺失父目录并采用原子写入。
2. **语言一致性校验**: 若 `catalog.language != profile.language`，立即抛出明确异常。
3. **过滤与分组保序**:
   - 按 `catalog.categories` 与 `catalog.rules` 的原始声明顺序遍历。
   - 自动跳过未作答、`no_preference` 以及档案中残留的孤儿 `rule_id`。
   - 若某个 `Category` 下无任何有效规则，省略该维度标题。
4. **Minimal 模式（默认 `with_examples: false`）**:
   - 每条有效规则仅输出 1 句精炼英文 `policy`（不附带代码块），最大化上下文效率。
5. **示例模式（`with_examples: true`）**:
   - 在每条 `policy` 下附上选中项的 `code`（标记为 **Good**）与未选中项的 `code`（标记为 **Bad**）。
6. **空状态处理**: 当所有规则均未作答或均为 `no_preference` 时，输出包含自动生成注释头的合法空 Markdown 文件，不报错。
7. **测试与质量**: 覆盖 Minimal 模式、示例模式、部分维度为空、全空状态与语言不匹配异常；通过 `bundle exec rspec` 与 `bundle exec rubocop`。