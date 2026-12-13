# Ticket 04: Post-stage RuboCop Config Compiler

- **Status**: Done (Merged to `main`, scope locked)
- **Blocked by**: `01: Rule Catalog Loader`, `02: Language-Scoped Profile Store & Incremental Diff`
- **Reference**: `docs/project_specification.md` (§3, §5.2), `docs/requirement_discovery.md` (ADR-002, ADR-003)

## Goal & Scope

实现 Ruby 专属的 Post-stage Linter 编译器，消费 `RuleCatalog` 与 `ProfileStore`，确定性地编译生成 `.rubocop_personal.yml`，在代码生成后通过 RuboCop 强制执行匹配规则并放行冲突的社区默认规则。

**Out of Scope**: 不生成 Markdown Policy（Ticket 03）、不做 CLI 封装（Ticket 05）、不编写自定义 AST RuboCop Cop、绝不修改项目原有的 `.rubocop.yml`。

## Behavioral Requirements & Acceptance Criteria

1. **输出路径与原子写入**: 默认写入 `<base_dir>/.rubocop_personal.yml`（支持自定义输出目录），自动创建缺失父目录并采用原子写入。
2. **模式映射语义**:
   - 跳过未作答、`no_preference`、孤儿 `rule_id`，以及 `rubocop.mode == "policy_only"` 的规则。
   - 收集所有 `rubocop.mode` 为 `"builtin"`（主动强制）和 `"partial"`（关闭冲突 Cop 放行）的 `rubocop.cops` 哈希。
3. **合并与冲突检测（Fail-Fast）**:
   - 多条有效规则配置到同一个 Cop 时，执行深度合并（不同参数共存，相同参数值一致时正常合并）。
   - 若两条有效规则对同一个 Cop 的同一参数赋予了互相矛盾的值（例如 `Enabled: true` vs `Enabled: false`），立即抛出明确的冲突异常（包含冲突的 Cop 名、参数名与涉及的 `rule_id`），绝不静默覆盖。
4. **空状态处理**: 当没有任何可导出的 Cop 时，输出包含自动生成注释头的合法空 YAML 文件，不报错。
5. **YAML 合法性**: 导出的 `.rubocop_personal.yml` 必须能被 `YAML.safe_load` 正常解析，且格式符合 RuboCop `inherit_from` 规范。
6. **测试与质量**: 覆盖 `builtin`、`partial`、`policy_only` 混合编译、同 Cop 无冲突合并、同 Cop 参数冲突 Fail-Fast、全空状态；通过 `bundle exec rspec` 与 `bundle exec rubocop`。