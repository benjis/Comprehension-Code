# 02: Prism AST & Composite Compliance Grader (Anti-Vacuous-Pass)

- **Approved Design**: `v1`
- **Source Commit**: `21c05bc847d3df3966ba4549ffa037456874d082`

## Structural Delta

| Component | Status | Responsibility | Delta Rationale |
| --- | --- | --- | --- |
| `ComprehensionCode::Benchmark::PrismNodeCollector` | 🔵 Added | 继承 `Prism::Visitor`，一次遍历收集 `calls`、`ifs`、`block_args`、`block_params` | 避免 6 项 AST 检查各自重复遍历语法树，使 `PrismCheckRegistry` 保持短小清晰 |
| `ComprehensionCode::Benchmark::ComplianceGrader` | 🟡 Modified | `validate_supported!` 校验通过后返回 `probe` 对象而非 `true` | 满足 RuboCop `Naming/PredicateMethod` 规则，同时保留校验失败即抛出 `CommandError` 的契约 |
| `PrismCheckRegistry` / `PrismGrader` / `CompositeGrader` | 🟢 As Designed | 按批准设计承担 Prism 规则注册、AST 解析判定与 RuboCop + Prism 组合防空洞通过评分 | 公开接口与批准设计一致 |

```diff
--- a/v1.md (Approved Skeleton)
+++ b/build-design.md (As-Built Commit 21c05bc847d3df3966ba4549ffa037456874d082)
@@ -1,6 +1,11 @@
+    class PrismNodeCollector < Prism::Visitor
+      attr_reader :calls, :ifs, :block_args, :block_params
+    end
+
     class ComplianceGrader
-      # Output: true 或抛出 CommandError
+      # Output: Probe 实例或抛出 CommandError
       def validate_supported!(probe)
       def call(solution_path:, rule_id:, option:, probe_option:, rule_option:)
     end
```

## Verification & Coverage

| Requirement / Rule | Status | Test Evidence / Gap |
| --- | --- | --- |
| `BR-001` (纯 `Prism` 标准库 AST 评分与不可读/语法错误降级为 `style_fail`) | ✅ Tested | [benchmark_prism_and_composite_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/acceptance/benchmark_prism_and_composite_spec.rb) (`AT-001`), [prism_grader_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/unit/benchmark/prism_grader_spec.rb) |
| `BR-002` (`CompositeGrader` 先跑隔离 RuboCop，失败短路，0 违规再跑 Prism 存在性校验) | ✅ Tested | [benchmark_prism_and_composite_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/acceptance/benchmark_prism_and_composite_spec.rb) (`AT-002`, `AT-003`), [composite_grader_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/unit/benchmark/composite_grader_spec.rb) |
| `BR-003` (反空洞通过：规避 `?:` 或 `&:sym` 时拒绝为 `style_fail` 并含 `Vacuous pass rejected`) | ✅ Tested | [benchmark_prism_and_composite_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/acceptance/benchmark_prism_and_composite_spec.rb) (`AT-002`, `AT-003`), [prism_check_registry_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/unit/benchmark/prism_check_registry_spec.rb) |
| `BR-004` (`ComplianceGrader` 语言无关分发边界，`RunCommand` 解耦且回归 Ticket 01 双向 RuboCop) | ✅ Tested | [compliance_grader_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/unit/benchmark/compliance_grader_spec.rb), [benchmark_run_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/acceptance/benchmark_run_spec.rb) |
| `BR-005` (`validate_supported!` 拒绝 `human` 及未注册 `prism` 规则并快速失败退出非 0) | ✅ Tested | [benchmark_prism_and_composite_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/acceptance/benchmark_prism_and_composite_spec.rb) (`AT-004`), [compliance_grader_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/unit/benchmark/compliance_grader_spec.rb) |
| `BR-006` (3 个代表性 Probe 的 6 项 Prism 检查、静态 RSpec 门控及好/坏/空洞片段契约测试) | ✅ Tested | [prism_check_registry_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/unit/benchmark/prism_check_registry_spec.rb), `benchmark/specs/{separate_select_map_vs_filter_map,ternary_vs_if_else_expression,symbol_to_proc_vs_explicit_block}_spec.rb` |
| `BR-007` (通过 `benchmark run` 端到端验证纯 Prism 与组合 Probe 的 Flip 及空洞拦截) | ✅ Tested | [benchmark_prism_and_composite_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/acceptance/benchmark_prism_and_composite_spec.rb) (`AT-001`..`AT-003`) |

## Goal & Scope

<details>
<summary>Unchanged from Approved Design (v1)</summary>

本切片扩展 **Compliance Grader**，在不引入任何外部原生 AST 依赖的前提下，基于 Ruby 3.4 标准库 `Prism` 实现确定性 AST 评分（`PrismGrader`）以及「隔离 RuboCop + Prism 存在性校验」组合评分（`CompositeGrader`），用于拦截因规避目标语法结构导致的 **Vacuous Pass（空洞通过）**。同时引入语言无关的 `ComplianceGrader` 分发边界，使 `RunCommand` 与具体评分实现解耦，并通过 3 个代表性 Probe（1 个纯 Prism 双向 Probe 与 2 个组合评分 Probe）在 `comprehension-code benchmark run` 中完成端到端验证。

</details>

## Usage

<details>
<summary>Unchanged from Approved Design (v1)</summary>

```text
$ bundle exec comprehension-code benchmark run \
    --target stub_agent \
    --rule separate_select_map_vs_filter_map

Running benchmark: run_id=20261217-110500-a1b2c3 target=stub_agent mode=policy_only
[1/2] separate_select_map_vs_filter_map (option a) ... pass (0.82s)
[2/2] separate_select_map_vs_filter_map (option b) ... pass (0.79s)
# Exit code: 0
```

```text
$ bundle exec comprehension-code benchmark run \
    --target vacuous_agent \
    --rule ternary_vs_if_else_expression

Running benchmark: run_id=20261217-110612-d4e5f6 target=vacuous_agent mode=policy_only
[1/2] ternary_vs_if_else_expression (option a) ... style_fail (0.94s - Vacuous pass rejected: expected a ternary IfNode (?:))
[2/2] ternary_vs_if_else_expression (option b) ... pass (0.88s)
# Exit code: 0
```

</details>

## Sketch & Data

### 核心领域对象与协作骨架（As-Built）

```ruby
module ComprehensionCode
  module Benchmark
    class PrismNodeCollector < Prism::Visitor
      # 单次 AST 遍历收集 CallNode、IfNode、BlockArgumentNode 与 BlockParametersNode。
      # Input: Prism::Node（通过 node.accept(collector) 驱动） — e.g., Prism.parse("users.map(&:email)").value
      # Output: 收集后的节点数组属性（calls, ifs, block_args, block_params） — e.g., block_args.size == 1
      attr_reader :calls, :ifs, :block_args, :block_params
    end

    class PrismCheckRegistry
      # 判断 (rule_id, option) 是否已注册 Prism AST 检查逻辑。
      # Input: rule_id 与 option — e.g., "ternary_vs_if_else_expression", "a"
      # Output: Boolean — e.g., true
      def registered?(rule_id, option)

      # 对 Prism::ParseResult 执行已注册的 AST 断言并返回 GradeResult。
      # Input: rule_id, option, parse_result — e.g., "separate_select_map_vs_filter_map", "b", Prism.parse("users.filter_map { ... }")
      # Output: GradeResult — e.g., GradeResult(status: "pass", offenses_count: 0, failure_reason: nil)
      def evaluate(rule_id:, option:, parse_result:)
    end

    class PrismGrader
      # 使用 Ruby 标准库 Prism 解析 solution.rb 并执行对应的 AST 规则检查。
      # Input: solution_path, rule_id, option — e.g., "/tmp/cc-bench/solution.rb", "separate_select_map_vs_filter_map", "a"
      # Output: GradeResult — e.g., GradeResult(status: "pass", offenses_count: 0, failure_reason: nil)
      def call(solution_path:, rule_id:, option:)
    end

    class CompositeGrader
      # 先执行隔离 RuboCop 检查，通过后再执行 Prism AST 存在性检查以拦截 Vacuous Pass。
      # Input: solution_path, rule_id, option, rubocop_config — e.g., "/tmp/cc-bench/solution.rb", "symbol_to_proc_vs_explicit_block", "a", RubocopConfig(...)
      # Output: GradeResult — e.g., GradeResult(status: "style_fail", offenses_count: 1, failure_reason: "Vacuous pass rejected: expected BlockArgumentNode (&:sym)")
      def call(solution_path:, rule_id:, option:, rubocop_config:)
    end

    class ComplianceGrader
      # 校验指定 Probe 的 Option A/B 是否均具备可执行评分器（不支持则抛出 CommandError）。
      # Input: Probe 实例 — e.g., Probe(rule_id: "ternary_vs_if_else_expression")
      # Output: 校验通过的 Probe 实例或抛出 CommandError — e.g., #<Probe rule_id: "ternary_vs_if_else_expression">
      def validate_supported!(probe)

      # 语言无关统一评分入口：路由至 RubocopGrader、PrismGrader 或 CompositeGrader。
      # Input: solution_path, rule_id, option, probe_option, rule_option — e.g., "/tmp/cc-bench/solution.rb", "ternary_vs_if_else_expression", "a"
      # Output: GradeResult — e.g., GradeResult(status: "style_fail", offenses_count: 1, failure_reason: "Vacuous pass rejected: expected a ternary IfNode (?:)")
      def call(solution_path:, rule_id:, option:, probe_option:, rule_option:)
    end
  end
end
```

### 目录与文件布局（As-Built）

- 源码：`lib/comprehension_code.rb`、`lib/comprehension_code/benchmark/{run_command,compliance_grader,composite_grader,prism_grader,prism_check_registry}.rb`
- 静态门控规格：`benchmark/specs/{separate_select_map_vs_filter_map,ternary_vs_if_else_expression,symbol_to_proc_vs_explicit_block}_spec.rb`
- 验收与单元测试：`spec/acceptance/benchmark_prism_and_composite_spec.rb`、`spec/acceptance/benchmark_run_spec.rb`、`spec/unit/benchmark/{compliance_grader,composite_grader,prism_grader,prism_check_registry}_spec.rb`

## Rules & Edge Cases

<details>
<summary>Unchanged from Approved Design (v1)</summary>

- **零额外原生依赖**：所有 AST 解析与遍历必须仅使用 Ruby 3.4 标准库 `Prism`，绝不引入外部原生解析 gem。
- **组合评分严格双通过**：需要组合评分的选项必须依次通过隔离 RuboCop 检查与 Prism AST 存在性检查；任一失败均判定为 `style_fail`，RuboCop 失败时短路不执行 Prism 检查。
- **反空洞通过（Anti-Vacuous-Pass）**：当代码通过 Functional Gate 且 RuboCop 报 0 违规、但未在 AST 中使用目标语法结构（如 `?:`、`&:sym`）时，必须拒绝为 `style_fail` 并给出明确原因。
- **语言无关编排边界**：`RunCommand` 仅依赖 `ComplianceGrader` 抽象边界（`validate_supported!` 与 `call`）及统一 `GradeResult`，不耦合 `Prism`、`RubocopGrader` 等 Ruby 专有实现。

</details>

## Assumptions & Trade-offs

<details>
<summary>Unchanged from Approved Design (v1)</summary>

- 组合评分通过「`grader == "rubocop"` 且 `(rule_id, option)` 在 `PrismCheckRegistry` 中已注册」隐式识别，不修改 `data/rules/probes_ruby_v1.yml`。
- `ComplianceGrader` 作为语言无关统一分发边界，`PrismCheckRegistry` 集中管理各规则的 AST 检查以利 Ticket 05 批量扩展。

</details>
