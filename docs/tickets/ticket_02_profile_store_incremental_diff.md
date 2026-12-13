# Ticket 02: Language-Scoped Profile Store & Incremental Diff

- **Status**: Done (Merged to `main`, scope locked)
- **Blocked by**: `01: Rule Catalog Loader`
- **Reference**: `docs/project_specification.md` (§3, §4.2), `docs/requirement_discovery.md` (ADR-004, ADR-006)

## Goal & Scope

实现按语言隔离的全局个人偏好档案持久化（`ComprehensionCode::ProfileStore` 与 `ComprehensionCode::ProfileError`），并结合 `RuleCatalog` 计算尚未作答的增量规则列表（`pending_rules`）。

**Out of Scope**: 不生成 Markdown Policy（Ticket 03）、不生成 RuboCop 配置（Ticket 04）、不做终端交互或 CLI 参数解析（Ticket 05）。

## External Contract

- **默认路径**: `~/.config/comprehension-workflow/policies/<language>_profile.yml`（支持 `base_dir:` 参数覆盖，供测试隔离）。
- **核心操作**:
  - `ProfileStore.load(language:, base_dir: nil)`
  - `#pending_rules(catalog:)`
  - `#record(rule_id:, choice:)`
  - `#save`
  - 只读查询：`#language`, `#file_path`, `#choice_for(rule_id)`, `#answers`
- **持久化 YAML 结构**:
  ```yaml
  version: 1
  language: ruby
  updated_at: "2026-12-13T14:30:00+11:00"
  answers:
    mutually_exclusive_branches: a
    unless_keyword: no_preference
  ```

## Behavioral Requirements & Acceptance Criteria

1. **Language 合法性校验**: `language` 必须匹配 `/\A[a-z0-9_]+\z/`，拒绝路径分隔符或 `..`，非法输入抛出 `ProfileError`。
2. **合法 Choice 集合**: `record` 与 `load` 严格限定 `choice` 仅允许 `"a"`、`"b"`、`"no_preference"`，非法值抛出 `ProfileError`。
3. **缺失初始化，损坏快速失败**:
   - 文件不存在时仅在内存中初始化空档案（`answers: {}`），不创建目录或文件。
   - 文件存在但不可读、YAML 非法（捕获 `Psych::Exception` 与 `SystemCallError`）、顶层非 Hash、语言不匹配、或含非法 `choice` 时，统一抛出 `ProfileError`，绝不静默覆盖。
4. **`updated_at` 宽容度**: `save` 始终写入 ISO 8601 格式的 `updated_at`；`load` 允许手改档案省略 `updated_at`，但若存在则必须为非空字符串。
5. **原子落盘**: `save` 自动 `FileUtils.mkdir_p` 创建父目录，并通过同目录临时文件写入 + `File.rename` 实现原子替换。
6. **增量计算与孤儿容错**:
   - `pending_rules(catalog:)` 先校验 `catalog.language == @language`（不匹配抛 `ProfileError`），再按 `catalog.rules` 原序返回未作答的 `Rule` 冻结数组。
   - 档案中存在已从新版题库移除的旧 `rule_id`（Orphaned Answer）时，`load` 保留不报错，且不影响 `pending_rules` 计算。
7. **测试隔离**: 所有 RSpec 测试使用临时目录，不读写本机真实的 `~/.config/`；通过 `bundle exec rspec` 与 `bundle exec rubocop`。