# Rule Catalog Schema 校验器与加载器（As-Built Design）

- **Approved Design**: `v2`
- **Source Commit**: `9f5b55d7fba9da65266b59110d18e36794a97afd`

## Structural Delta

| Added / Adjusted Unit | Responsibility | Why Split |
| --- | --- | --- |
| `ComprehensionCode::RuleCatalogLoader` | 读取并解析 YAML 文件，校验顶层元数据与 `categories`，编排加载流程并构造 `RuleCatalog`。 | 将文件解析、顶层校验与整体编排从 `RuleCatalog` 拆出，使 `RuleCatalog` 保持为纯只读数据容器与查询接口，并满足方法长度 <= 10 行与单一职责约束。 |
| `ComprehensionCode::RuleBuilder` | 校验 `rules` 数组（`rule_id` 唯一性、已声明 `category`、`title`）并构建冻结的 `Rule` 列表。 | 按领域层级拆分规则构建职责，避免单类承担多层嵌套校验导致认知负荷过高。 |
| `ComprehensionCode::RuleOptionBuilder` | 校验 `options` 键集（`a`/`b`）与 `rubocop` 模式/cops 约束，构建并深冻 `RuleOption` 与 `RubocopConfig`。 | 隔离选项与 RuboCop 配置的细粒度校验及递归冻结逻辑，便于独立单测与演进。 |
| `ComprehensionCode::SchemaValidator` | 提供通用非空字符串、非空数组、Hash、唯一标识校验及 `freeze_nested` 递归冻结能力。 | 抽离 Loader 与 Builder 共用的基础校验与深冻原语，消除跨类重复代码。 |

## Goal & Scope

本切片初始化基于 Ruby 3.4.13（RVM `comprehension-code` gemset，含 RSpec 与 RuboCop）的项目基础环境，落地包含 5 个分类、30 道 Ruby 风格二选题的标准规则库文件 `data/rules/ruby_v1.yml`，并实现带强 Schema 校验的只读规则库加载器 `ComprehensionCode::RuleCatalog` 及其领域模型与 RSpec 单元测试。

本切片**不包含**用户答题档案持久化（Ticket 2）、Markdown/RuboCop 双产物导出（Ticket 3）、Thor CLI 交互（Ticket 4），也不包含自定义 RuboCop Cop 或评测 Runner。

## Usage

```ruby
require "comprehension_code"

# 正常加载与查询
catalog = ComprehensionCode::RuleCatalog.load("data/rules/ruby_v1.yml")
catalog.version                                   # => 1
catalog.language                                  # => "ruby"
catalog.categories.map { |cat| cat.id }           # => ["branching_and_flow", ...]
catalog.rule_ids                                  # => ["mutually_exclusive_branches", ...]

rule = catalog.find_rule("mutually_exclusive_branches")
rule.title                                        # => "互斥业务结果的表达"
rule.options["a"].policy                          # => "For mutually exclusive business outcomes, ..."
rule.options["a"].rubocop.mode                    # => "partial"
rule.options["a"].rubocop.cops                    # => { "Style/GuardClause" => { "Enabled" => false } }

branching_rules = catalog.find_rules_by_category("branching_and_flow")
catalog.find_rule("nonexistent")                  # => nil

# 异常路径：Schema 校验失败、文件缺失或 YAML 语法错误
begin
  ComprehensionCode::RuleCatalog.load("spec/fixtures/invalid_catalog.yml")
rescue ComprehensionCode::RuleCatalog::ValidationError => error
  error.message
  # => "rule 'modifier_if_usage' option 'b': rubocop.cops must be a non-empty Hash when mode is 'builtin'"
end
```

## Sketch & Data

```mermaid
flowchart LR
  step_catalog_load["RuleCatalog.load(path)"] --> step_loader["RuleCatalogLoader#load"]
  step_loader --> step_validator["SchemaValidator (校验与递归冻结)"]
  step_loader --> step_rule_builder["RuleBuilder#build_all(raw_rules)"]
  step_rule_builder --> step_option_validate["RuleOptionBuilder#validate_all(raw_options:, rule_context:)"]
  step_rule_builder --> step_option_build["RuleOptionBuilder#build_all(raw_options:)"]
  step_loader --> step_catalog_new["RuleCatalog.new(version:, language:, categories:, rules:)"]
```

输入 YAML 骨架示例（单条规则与 Ruby 领域模型的对照）：

```yaml
version: 1
language: ruby
categories:
  - id: branching_and_flow
    name: "Branching & Control Flow"
rules:
  - rule_id: mutually_exclusive_branches
    category: branching_and_flow
    title: "互斥业务结果的表达"
    options:
      a:
        label: "显式 if/else 分支"
        policy: "For mutually exclusive business outcomes, use an explicit `if/else` branch."
        code: |
          if order.valid?
            charge(order)
          else
            log_invalid(order)
          end
        rubocop:
          mode: partial
          cops:
            Style/GuardClause:
              Enabled: false
      b:
        label: "Early Return / Guard Clause"
        policy: "Use early returns for edge cases."
        code: "return log_invalid(order) unless order.valid?"
        rubocop:
          mode: builtin
          cops:
            Style/GuardClause:
              Enabled: true
```

```ruby
module ComprehensionCode
  # 不可变领域值对象
  Category = Data.define(:id, :name)
  RubocopConfig = Data.define(:mode, :cops)
  RuleOption = Data.define(:key, :label, :policy, :code, :rubocop)
  Rule = Data.define(:rule_id, :category, :title, :options)

  module SchemaValidator
    def validate_non_blank_string(value:, context:, error_class:); end
    def validate_non_empty_array(value:, context:, error_class:); end
    def validate_hash(value:, context:, error_class:); end
    def validate_unique_id(id:, seen_ids:, context:, error_class:); end
    def freeze_nested(value); end
  end

  class RuleOptionBuilder
    include SchemaValidator

    VALID_OPTION_KEYS = %w[a b].freeze
    VALID_RUBOCOP_MODES = %w[builtin partial policy_only].freeze

    def initialize(error_class:); end
    def validate_all(raw_options:, rule_context:); end
    def build_all(raw_options:); end
  end

  class RuleBuilder
    include SchemaValidator

    def initialize(category_ids:, error_class:); end
    def build_all(raw_rules); end
  end

  class RuleCatalogLoader
    include SchemaValidator

    def initialize(path:, error_class:); end
    def load; end
  end

  class RuleCatalog
    class ValidationError < StandardError; end

    # 从 YAML 文件路径读取、强校验并返回只读 RuleCatalog 实例
    def self.load(path); end

    # 关键字参数初始化（由 RuleCatalogLoader#load 调用）
    def initialize(version:, language:, categories:, rules:); end

    attr_reader :version, :language, :categories, :rules

    # 按 rule_id 精确查找 Rule，不存在返回 nil
    def find_rule(rule_id); end

    # 返回属于指定 category_id 的只读 Rule 数组（保持定义顺序；无匹配返回空数组）
    def find_rules_by_category(category_id); end

    # 返回所有 rule_id 的只读数组（保持定义顺序）
    def rule_ids; end
  end
end
```

主要文件布局：
- 环境与依赖：`.ruby-version`（`3.4.13`）、`.ruby-gemset`（`comprehension-code`）、`Gemfile`、`Gemfile.lock`（`rspec`、`rubocop`）
- 代码风格配置：`.rubocop.yml`（最小过渡配置：关闭与低认知负荷风格冲突的 `Style/GuardClause`、`Style/SymbolProc`、`Style/IfUnlessModifier`、`Style/NegatedIf` 等，并将 `Metrics/MethodLength` 设为 `Max: 10`；待 Ticket 3 实现后替换为生成的 `.rubocop_personal.yml`）
- 规则数据：`data/rules/ruby_v1.yml`（按附录原文写入 5 个 `categories` 与 30 条 `rules`）
- 源码：`lib/comprehension_code.rb`、`lib/comprehension_code/{category,rubocop_config,rule_option,rule,schema_validator,rule_option_builder,rule_builder,rule_catalog_loader,rule_catalog}.rb`
- 验收测试：`spec/spec_helper.rb`、`spec/acceptance/rule_catalog_spec.rb`
- 单元测试：`spec/unit/{rule_catalog_spec,rule_catalog_loader_spec,rule_builder_spec,rule_option_builder_spec,schema_validator_spec}.rb`

## Rules & Edge Cases

- **文件与 YAML 解析**：使用 `YAML.safe_load_file` 安全解析。文件不存在、不可读、YAML 语法错误或顶层节点不是 Hash 时，统一抛出 `ComprehensionCode::RuleCatalog::ValidationError` 并附带路径与原因。
- **顶层元数据**：`version` 必须为正整数（`Integer` 且 `> 0`）；`language` 必须为非空非纯空白字符串。
- **分类校验（`categories`）**：必须为非空数组；每项必须为 Hash，且包含非空非纯空白字符串 `id` 与 `name`；`id` 在 `categories` 内不得重复。
- **规则校验（`rules`）**：必须为非空数组；每条规则必须为 Hash，包含：
  - 非空非纯空白字符串 `rule_id`，全局唯一不得重复；
  - 非空非纯空白字符串 `category`，必须已在顶层 `categories` 中声明；
  - 非空非纯空白字符串 `title`；
  - `options` 必须为 Hash，且键集合**精确等于** `["a", "b"]`（缺失 `a`/`b` 或包含额外键均报错）。
- **选项与 RuboCop 校验（`options.a` / `options.b`）**：
  - 每个选项必须为 Hash，且 `label`、`policy`、`code` 均为非空非纯空白字符串；
  - `rubocop` 必须为 Hash，`mode` 必须为 `"builtin"`、`"partial"`、`"policy_only"` 三者之一；
  - 当 `mode` 为 `"builtin"` 或 `"partial"` 时，`cops` 必须为非空 Hash（每个 Cop 名为非空字符串，对应配置为 Hash）；
  - 当 `mode` 为 `"policy_only"` 时，`cops` 必须为空 Hash（`{}`）。
- **错误信息定位**：所有 `ValidationError` 必须包含清晰定位信息（如分类索引/ID、规则索引/`rule_id`、选项键 `a`/`b` 及具体字段名），便于快速修复 YAML。
- **只读性与顺序保证**：`categories`、`rules`、`rule_ids`、`find_rules_by_category` 返回值以及 `Rule#options`、`RubocopConfig#cops` 均做递归冻结（freeze），并保持 YAML 中的原始声明顺序。
- **编码与结构约束**：严格遵守低认知负荷编码要求（互斥分支使用显式 `if/else`、正向谓词无双重否定、显式布尔判断、方法不超过 10 行、块级 `private` 置于类底部、2 个及以上参数使用关键字参数），并通过基于最小过渡 `.rubocop.yml` 的 RuboCop 检查。

## Trade-offs

- 选择使用 Ruby 3.2+ 内置 `Data.define` 定义不可变领域模型（`Category`、`Rule`、`RuleOption`、`RubocopConfig`），而非手动编写 `class` + `attr_reader`，因为 `Data.define` 天然提供不可变性、值相等比较与关键字参数构造，零样板代码且语义清晰。
- 选择将文件缺失和 YAML 语法错误统一包装为 `RuleCatalog::ValidationError`，而非直接透传 `Errno::ENOENT` / `Psych::SyntaxError`，因为上层调用方（后续 CLI 与 Exporter）只需捕获单一异常类型即可统一展示友好的定位错误。
- 选择在 `Rule#options` 与 `RuleCatalog` 查询接口中统一使用 String 键（`"a"`、`"b"`、`"branching_and_flow"`），而非强制转换为 Symbol，因为直接与 YAML 解析结果保持一致，避免外部输入动态转 Symbol 带来隐式转换成本。
- 选择将所有校验规则收口在 `RuleCatalog.load` 一次性完成并构建不可变对象树，而非延迟校验，因为规则库规模小（30 条），启动即快速失败（fail-fast）能确保后续 Ticket 拿到的 `RuleCatalog` 永远合法。
- **实现阶段结构权衡**：将加载与校验职责从 `RuleCatalog` 拆分为 `RuleCatalogLoader`、`RuleBuilder`、`RuleOptionBuilder` 与共用 `SchemaValidator` 模块，而非全部内联在 `RuleCatalog` 单类中；虽然增加了内部文件数，但使每个类职责单一、所有方法控制在 10 行以内，并使前置防御校验与纯领域对象构建清晰分离且可独立单测。
