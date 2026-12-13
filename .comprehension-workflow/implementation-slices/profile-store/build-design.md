# ProfileStore 与增量规则 Diff（Ticket 02）

- **Approved Design**: `v1`
- **Source Commit**: `bad4a46a3775748a4a24b043c9f8594839917acd`

## Structural Delta

| Class / Module | Responsibility | Reason for Split |
| :--- | :--- | :--- |
| `ComprehensionCode::ProfileValidator` | 聚合语言格式、YAML 档案结构、`rule_id`、`choice` 与 `RuleCatalog` 语言一致性的防御性校验 | 将校验逻辑与 `ProfileStore` 的 YAML 持久化及增量 Diff 业务逻辑分离，满足个人编码策略及 `Metrics/ClassLength` 上限约束 |

## Goal & Scope

实现按语言隔离的个人偏好档案持久化（`ComprehensionCode::ProfileStore` 与 `ComprehensionCode::ProfileError`），并基于 `RuleCatalog` 计算尚未作答的增量规则列表（`pending_rules`）。

本切片**不包含** Markdown Policy 导出（Ticket 03）、RuboCop 配置导出（Ticket 04）以及 CLI 交互与参数解析（Ticket 05）。

## Usage

```ruby
# 1. 加载或初始化档案（文件不存在时仅在内存中初始化空档案，不创建文件或目录）
store = ComprehensionCode::ProfileStore.load(language: "ruby", base_dir: "/tmp/policies")
store.file_path #=> "/tmp/policies/ruby_profile.yml"
store.answers   #=> {}

# 2. 结合 RuleCatalog 计算待作答规则，并记录选择后原子落盘
catalog = ComprehensionCode::RuleCatalog.load("data/rules/ruby_v1.yml")
pending = store.pending_rules(catalog: catalog)
store.record(rule_id: pending.first.rule_id, choice: "a")
store.choice_for(pending.first.rule_id) #=> "a"
store.save

# 3. 非法输入、语言不匹配或损坏的 YAML 均快速抛出 ProfileError
ComprehensionCode::ProfileStore.load(language: "../etc") #=> raises ComprehensionCode::ProfileError
store.record(rule_id: "unless_keyword", choice: "c")     #=> raises ComprehensionCode::ProfileError
```

## Sketch & Data

```mermaid
flowchart LR
  step_load["ProfileStore.load"] --> step_val_lang["ProfileValidator.validate_language!"]
  step_val_lang --> step_read_yaml["读取 YAML 并在存在时调用 ProfileValidator.validate_profile_data!"]
  step_read_yaml --> step_pending["ProfileStore#pending_rules(catalog:)"]
  step_pending --> step_val_cat["ProfileValidator.validate_catalog_language!"]
  step_pending --> step_record["ProfileStore#record(rule_id:, choice:)"]
  step_record --> step_val_rec["ProfileValidator.validate_rule_id! / validate_choice!"]
  step_record --> step_save["ProfileStore#save（mkdir_p + Tempfile + File.rename）"]
```

**外部输入示例 Schema（`<language>_profile.yml`）**：

```yaml
version: 1
language: ruby
updated_at: "2026-12-13T14:30:00+11:00" # 可选；若存在须为非空 String
answers:
  mutually_exclusive_branches: a         # 仅允许 "a" | "b" | "no_preference"
  unless_keyword: no_preference
```

**核心领域模型骨架**：

```ruby
module ComprehensionCode
  class ProfileError < StandardError; end

  class ProfileValidator
    # 校验 language 是否符合 /\A[a-z0-9_]+\z/ 格式，非法则抛出 ProfileError
    def self.validate_language!(language)

    # 校验已解析档案 Hash 的 version、language、可选 updated_at 与 answers
    def self.validate_profile_data!(data:, expected_language:)

    # 校验 rule_id 为非空白字符串，非法则抛出 ProfileError
    def self.validate_rule_id!(rule_id)

    # 校验 choice 属于 "a" / "b" / "no_preference"，非法则抛出 ProfileError
    def self.validate_choice!(choice)

    # 校验 catalog.language 与档案 language 一致，不匹配则抛出 ProfileError
    def self.validate_catalog_language!(catalog:, expected_language:)
  end

  class ProfileStore
    # 从 base_dir（默认 ~/.config/comprehension-workflow/policies）加载或初始化空档案
    def self.load(language:, base_dir: nil)

    # 使用已校验的语言、档案路径与初始作答哈希构造实例
    def initialize(language:, file_path:, answers:)

    attr_reader :language, :file_path

    # 返回当前已记录作答的只读冻结 Hash（rule_id => choice）
    def answers

    # 查询单个 rule_id 的作答（未作答返回 nil）
    def choice_for(rule_id)

    # 校验 catalog.language == @language 后，按 catalog.rules 原序返回未作答的 Rule 冻结数组
    def pending_rules(catalog:)

    # 校验 rule_id 与 choice 合法性并在内存中更新作答（不自动写盘）
    def record(rule_id:, choice:)

    # 创建父目录并通过同目录临时文件 + File.rename 原子写入 YAML（自动写入 ISO 8601 updated_at）
    def save
  end
end
```

**主要文件布局**：

- `lib/comprehension_code.rb`
- `lib/comprehension_code/profile_store.rb`
- `lib/comprehension_code/profile_validator.rb`
- `spec/acceptance/profile_store_spec.rb`
- `spec/unit/profile_store_spec.rb`
- `spec/unit/profile_validator_spec.rb`

## Rules & Edge Cases

- **路径与语言校验**：`language` 必须匹配 `/\A[a-z0-9_]+\z/`（拒绝 `/`、`\`、`..` 及空值）；默认目录为 `File.expand_path("~/.config/comprehension-workflow/policies")`，传入 `base_dir:` 时覆盖默认目录。
- **Choice 与键值约束**：`record` 与 `load` 严格限定 `choice` 为 `"a"`、`"b"`、`"no_preference"`；档案中 `answers` 的键须为非空字符串。
- **损坏快速失败**：文件存在但不可读（`SystemCallError`）、YAML 语法错误或含不安全别名/类型（`Psych::Exception`，使用 `YAML.safe_load_file` 解析）、顶层非 `Hash`、`version` 非正整数 `1`、`language` 与入参不一致、`answers` 非 `Hash` 时，均抛出 `ProfileError`，绝不静默覆盖原文件。
- **`updated_at` 宽容度**：`save` 始终写入带时区的 ISO 8601 字符串（`Time.now.iso8601`）；`load` 允许省略 `updated_at`，但若存在则必须为非空 `String`（`!value.strip.empty?`）。
- **孤儿作答容错**：`load` 保留新版题库中已移除的旧 `rule_id`（Orphaned Answer）且不报错；`pending_rules` 仅按 `catalog.rules` 过滤未出现在 `@answers` 中的规则，不受孤儿键影响。
- **原子落盘**：`save` 先 `FileUtils.mkdir_p(File.dirname(@file_path))`，再在同目录下创建临时文件写入并关闭后执行 `File.rename`，确保异常中断不会损坏已有档案。

## Trade-offs

- **Choose `YAML.safe_load_file` without `permitted_classes` over `YAML.load_file`** because 档案仅包含标量与 Hash，禁用任意类与别名反序列化可与 `RuleCatalogLoader` 保持一致的安全边界。
- **Choose preserving orphaned answers in `@answers` over pruning on `load`** because 题库版本升级或临时切换时不应静默丢弃用户的历史偏好记录，且不影响 `pending_rules` 与后续导出过滤。
- **Choose extracting `ProfileValidator` over keeping all validation inside `ProfileStore`** because 分离防御性校验与持久化/增量 Diff 逻辑能使主流程更易阅读，并保持两个类均在 100 行以内。
