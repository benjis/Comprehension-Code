# Ticket 01: Rule Catalog Loader

- **Status**: Done (Merged to `main`, scope locked)
- **Blocked by**: None
- **Reference**: `docs/project_specification.md` (§4.1), `docs/requirement_discovery.md` (ADR-001, ADR-002)

## Goal & Scope

建立单源真相的数据底座：落地 5 个维度、30 道 Ruby 风格二选题的静态规则库 `data/rules/ruby_v1.yml`，并实现带强 Schema 校验的只读加载器 `ComprehensionCode::RuleCatalog` 及不可变领域模型。

## Delivered Capabilities

1. **Seed Catalog**: `data/rules/ruby_v1.yml`（5 `categories`、30 `rules`）。
2. **Immutable Value Objects** (`Data.define`): `Category`, `Rule`, `RuleOption`, `RubocopConfig`。
3. **Strict Loader**: `ComprehensionCode::RuleCatalog.load(path)`（内部拆分为 `RuleCatalogLoader`、`RuleBuilder`、`RuleOptionBuilder` 及 `SchemaValidator`）。
4. **Read-Only Queries**: `#version`, `#language`, `#categories`, `#rules`, `#rule_ids`, `#find_rule(rule_id)`, `#find_rules_by_category(category_id)`。
5. **Baseline Environment**: `.ruby-version` (`3.4.13`), `.ruby-gemset` (`comprehension-code`), `Gemfile`, 最小过渡 `.rubocop.yml` 与完整 RSpec 单元测试。

## Acceptance Criteria (Locked)

- 合法 `data/rules/ruby_v1.yml` 全量加载并校验通过。
- 文件缺失、不可读、YAML 语法/安全错误（`Psych::Exception`、`SystemCallError`）或任何 Schema 违规均快速失败，统一抛出 `ComprehensionCode::RuleCatalog::ValidationError`。
- `options` 键集合严格等于 `["a", "b"]`；`rubocop.mode` 与 `cops` 非空约束严格联动。
- 所有返回对象与嵌套集合深度冻结，且严格保持 YAML 原始声明顺序。