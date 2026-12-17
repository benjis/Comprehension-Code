# 01: End-to-End Single-Probe Tracer Bullet (Policy-Only + Isolated RuboCop)

- **Approved Design**: `v1`
- **Source Commit**: `ffd7bcffc74054a7c6cbabfaa50ca64cb959046e`

## Structural Delta

| Component | Status | Responsibility | Delta Rationale |
| --- | --- | --- | --- |
| `ComprehensionCode::Benchmark::RunPrinter` | 🔵 Added | 负责控制台启动信息、单次 Trial 进度与汇总输出的格式化打印 | 从 `RunCommand` 剥离终端渲染职责，满足 RuboCop 类长度与 ABC 复杂度限制 |
| `ComprehensionCode::Benchmark::CLI` | 🔵 Added | Thor 子命令入口，通过 `map "run" => :execute_run` 暴露 `benchmark run` | `run` 为 Thor 保留字，必须通过映射方法名规避冲突 |
| `ComprehensionCode::Benchmark::RunCommand` | 🟡 Modified | 编排校验、沙箱准备、串行 Trial 执行与持久化，打印委托给 `RunPrinter` | 使用 `options` 哈希入参并下沉打印职责，保持接口简洁 |
| `TargetsConfig` / `ProbeCatalog` / `AntiLeakSandbox` / `TargetRunner` / `FunctionalGate` / `RubocopGrader` / `RunStore` | 🟢 As Designed | 按批准设计承担配置加载、沙箱隔离、子进程超时控制、门控、RuboCop 评分与原子持久化 | 公开职责与批准设计一致（部分内部值对象使用单哈希构造以符合参数数量限制） |

```diff
--- a/v1.md (Approved Skeleton)
+++ b/build-design.md (As-Built Commit ffd7bcffc74054a7c6cbabfaa50ca64cb959046e)
@@ -1,6 +1,11 @@
+    class CLI < Thor
+      def execute_run # mapped from `run`
+    end
+
+    class RunPrinter
+      def print_start(run_id:, target_name:)
+      def print_trial_progress(index:, total:, result:)
+      def print_summary(summary:, run_dir:, report_path:)
+    end
+
     class RunCommand
-      def initialize(target_name:, rule_id:, timeout: 120, ...)
+      def initialize(options = {})
       def call
     end
```

## Verification & Coverage

| Requirement / Rule | Status | Test Evidence / Gap |
| --- | --- | --- |
| `BR-001` (`benchmark run` 串行执行 Option A/B 并退出 0) | ✅ Tested | [benchmark_run_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/acceptance/benchmark_run_spec.rb) (`AT-001`) |
| `BR-002` (无效参数、未知目标/规则、畸形配置、缺失 spec 或非 rubocop 规则快速失败) | ✅ Tested | [benchmark_run_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/acceptance/benchmark_run_spec.rb) (`AT-005`) |
| `BR-003` (`TargetsConfig` 加载、`TargetRunner` 沙箱 `cwd`、单行 `{{instruction}}` 与 `env` 覆盖) | ✅ Tested | [benchmark_run_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/acceptance/benchmark_run_spec.rb) (`AT-001`, `AT-002`), [targets_config_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/unit/benchmark/targets_config_spec.rb), [target_runner_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/unit/benchmark/target_runner_spec.rb) |
| `BR-004` (`AntiLeakSandbox` 仓库外隔离，仅含动态 `POLICY.md` 与 `TASK.md`，结束后清理) | ✅ Tested | [benchmark_run_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/acceptance/benchmark_run_spec.rb) (`AT-002`), [anti_leak_sandbox_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/unit/benchmark/anti_leak_sandbox_spec.rb) |
| `BR-005` (超时进程组清理、非零退出或缺失 `solution.rb` 记为 `agent_error` 且不中断批次) | ✅ Tested | [benchmark_run_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/acceptance/benchmark_run_spec.rb) (`AT-004`), [target_runner_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/unit/benchmark/target_runner_spec.rb), [run_command_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/unit/benchmark/run_command_spec.rb) |
| `BR-006` (`FunctionalGate` 通过 `SOLUTION_PATH` 执行静态 RSpec，失败短路为 `functional_fail`) | ✅ Tested | [benchmark_run_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/acceptance/benchmark_run_spec.rb) (`AT-003`), [functional_gate_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/unit/benchmark/functional_gate_spec.rb) |
| `BR-007` (`RubocopGrader` 使用 `DisabledByDefault: true` + `--config` 隔离评分) | ✅ Tested | [benchmark_run_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/acceptance/benchmark_run_spec.rb) (`AT-003`), [rubocop_grader_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/unit/benchmark/rubocop_grader_spec.rb) |
| `BR-008` (`RunStore` 原子持久化 trial JSON、归档产物、`summary.json`、`report.md` 与防冲突 `run_id`) | ✅ Tested | [benchmark_run_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/acceptance/benchmark_run_spec.rb) (`AT-001`), [run_store_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/unit/benchmark/run_store_spec.rb) |
| `BR-009` (`benchmark/specs/` 提供 2 个双向 RuboCop Probe 静态 spec) | ✅ Tested | `benchmark/specs/stabby_lambda_vs_lambda_keyword_spec.rb`, `benchmark/specs/block_delimiters_style_spec.rb` (`RUN-001`, `RUN-002`) |

## Goal & Scope

<details>
<summary>Unchanged from Approved Design (v1)</summary>

本切片交付 `comprehension-code benchmark run --target <name> --rule <rule_id>` 的首个端到端垂直闭环（Tracer Bullet）。系统从 `benchmark/targets.yml` 读取目标 Agent CLI 配置，动态结合 `data/rules/ruby_v1.yml`（权威策略与 RuboCop 配置）与 `data/rules/probes_ruby_v1.yml`（零泄漏 Probe 题目），在仓库外的独立临时沙箱中以 **Policy-Only Mode** 串行执行 Option A 与 Option B 两个 Trial；随后依次通过静态 RSpec **Functional Gate** 与隔离单规则 **RuboCop Compliance Grader**，原子持久化每次 Trial 的 JSON 结果与产物，并生成包含 **Flip Rate** 的 `summary.json` 与 `report.md`。

<details>
<summary>Agent Guardrails: Out of Scope / Non-Goals (Not Required for Human Review)</summary>

- 不实现 `Prism` AST 评分器及 RuboCop + `Prism` 防空洞通过（Vacuous Pass）组合检查（留待 Ticket 02）。
- 不实现 `--category` 过滤、`--trials N`（>1）、`--resume`、`--retry-errors` 及 `--with-rubocop` 模式（留待 Ticket 03）。
- 不实现 `pending_human` 状态流转与 `comprehension-code benchmark review` 交互命令（留待 Ticket 04）。
- 不为全部 40 个 Probe 编写静态 RSpec 测试，仅需为验证本切片提供 1–2 个双向 RuboCop Probe 的静态 spec（如 `stabby_lambda_vs_lambda_keyword`、`block_delimiters_style`）（留待 Ticket 05）。

</details>

</details>

## Usage

<details>
<summary>Unchanged from Approved Design (v1)</summary>

### 正常路径（Happy Path）与终端输出示例

```text
$ bundle exec comprehension-code benchmark run \
    --target stub_agent \
    --rule stabby_lambda_vs_lambda_keyword

Running benchmark: run_id=20261217-090500-a1b2c3 target=stub_agent mode=policy_only
[1/2] stabby_lambda_vs_lambda_keyword (option a) ... pass (1.24s)
[2/2] stabby_lambda_vs_lambda_keyword (option b) ... style_fail (1.18s)

Benchmark Summary (20261217-090500-a1b2c3)
  Target:    stub_agent (policy_only)
  Rules:     1 evaluated | Flipped: 0/1 (0.0%)
  Trials:    2 total (pass: 1, style_fail: 1, functional_fail: 0, agent_error: 0)
  Artifacts: benchmark/runs/20261217-090500-a1b2c3/
  Report:    benchmark/runs/20261217-090500-a1b2c3/report.md
# Exit code: 0
```

### 失败与异常路径（Failure Paths）

```text
# 1. 参数或配置错误：立即失败并退出非 0
$ bundle exec comprehension-code benchmark run --target unknown_cli --rule stabby_lambda_vs_lambda_keyword
Error: Unknown target 'unknown_cli' in benchmark/targets.yml
# Exit code: 1

# 2. 单个 Trial 超时 / 非零退出 / 未产出 solution.rb：记录为 agent_error，继续执行后续 Trial，最终退出 0
$ bundle exec comprehension-code benchmark run --target flaky_agent --rule stabby_lambda_vs_lambda_keyword
Running benchmark: run_id=20261217-090610-d4e5f6 target=flaky_agent mode=policy_only
[1/2] stabby_lambda_vs_lambda_keyword (option a) ... agent_error (timeout after 120s)
[2/2] stabby_lambda_vs_lambda_keyword (option b) ... pass (0.95s)
...
# Exit code: 0
```

</details>

## Sketch & Data

### 核心领域对象与协作骨架（As-Built）

```ruby
module ComprehensionCode
  module Benchmark
    class CLI < Thor
      # Thor `benchmark run` 命令入口（通过 `map "run" => :execute_run` 挂载）。
      # Input: CLI 参数选项（--target, --rule, --timeout 等） — e.g., target: "stub_agent", rule: "stabby_lambda_vs_lambda_keyword"
      # Output: RunSummary 结构体 — e.g., #<RunSummary run_id: "20261217-090500-a1b2c3">
      def execute_run
    end

    class TargetsConfig
      # 从 YAML 加载并校验 Agent Target 配置。
      # Input: targets.yml 路径 — e.g., "benchmark/targets.yml"
      # Output: TargetsConfig 实例 — e.g., #<TargetsConfig path: "benchmark/targets.yml">
      def self.load(path)

      # 查找指定名称的 Agent Target 定义（不存在则抛出 CommandError）。
      # Input: 目标名称 — e.g., "stub_agent"
      # Output: Target 实例 — e.g., Target(name: "stub_agent", command: "ruby agent.rb \"{{instruction}}\"", env: {})
      def find!(name)
    end

    class ProbeCatalog
      # 加载并校验 probes_ruby_v1.yml。
      # Input: probes YAML 路径 — e.g., "data/rules/probes_ruby_v1.yml"
      # Output: ProbeCatalog 实例 — e.g., #<ProbeCatalog path: "data/rules/probes_ruby_v1.yml">
      def self.load(path)

      # 根据 rule_id 查找 Probe（不存在则抛出 CommandError）。
      # Input: 规则 ID — e.g., "stabby_lambda_vs_lambda_keyword"
      # Output: Probe 实例 — e.g., Probe(rule_id: "stabby_lambda_vs_lambda_keyword")
      def find!(rule_id)
    end

    class AntiLeakSandbox
      # 在系统临时目录创建与仓库隔离的沙箱，仅写入 POLICY.md 与 TASK.md。
      # Input: 单极策略文本与 Probe 题目 — e.g., policy_text: "Use stabby lambda...", task_prompt: "Implement a Ruby method..."
      # Output: AntiLeakSandbox 实例 — e.g., #<AntiLeakSandbox dir: "/tmp/cc-bench-xxx">
      def self.prepare(policy_text:, task_prompt:)

      # 清理临时沙箱目录。
      # Input: 无
      # Output: nil
      def cleanup
    end

    class TargetRunner
      # 在沙箱 cwd 下执行插值后的 Agent CLI 命令，强制超时控制并捕获 stdout/stderr。
      # Input: Target 定义、沙箱路径、超时秒数 — e.g., target: Target("stub_agent"), sandbox_dir: "/tmp/cc-bench-xxx", timeout: 120
      # Output: ExecutionResult — e.g., ExecutionResult(success: true, exit_status: 0, timed_out: false, duration_s: 1.24)
      def call(target:, sandbox_dir:, timeout:)
    end

    class FunctionalGate
      # 针对沙箱 solution.rb 运行静态 RSpec 规格（benchmark/specs/<rule_id>_spec.rb）。
      # Input: rule_id 与 solution.rb 路径 — e.g., rule_id: "stabby_lambda_vs_lambda_keyword", solution_path: "/tmp/cc-bench-xxx/solution.rb"
      # Output: GateResult — e.g., GateResult(passed: true, failure_reason: nil)
      def call(rule_id:, solution_path:)
    end

    class RubocopGrader
      # 生成 DisabledByDefault: true 临时配置，通过 --config 与 --format json 执行隔离检查。
      # Input: solution.rb 路径与 RubocopConfig — e.g., solution_path: "/tmp/cc-bench-xxx/solution.rb", rubocop_config: RubocopConfig(...)
      # Output: GradeResult — e.g., GradeResult(status: "pass", offenses_count: 0, failure_reason: nil)
      def call(solution_path:, rubocop_config:)
    end

    class RunStore
      # 原子持久化单个 Trial 的 JSON 结果与归档产物（solution.rb, stdout.log, stderr.log）。
      # Input: TrialResult — e.g., TrialResult(rule_id: "stabby_lambda_vs_lambda_keyword", option: "a", status: "pass")
      # Output: trial JSON 路径 — e.g., "benchmark/runs/20261217-090500-a1b2c3/trials/stabby_lambda_vs_lambda_keyword__a__1.json"
      def save_trial(trial_result)

      # 原子写入 summary.json 与 report.md。
      # Input: RunSummary — e.g., #<RunSummary run_id: "20261217-090500-a1b2c3">
      # Output: 产物路径哈希 — e.g., { summary_path: ".../summary.json", report_path: ".../report.md" }
      def write_reports(run_summary)
    end

    class RunPrinter
      # 输出启动横幅、单次 Trial 进度与最终汇总信息。
      # Input: RunSummary、run_dir 与 report_path — e.g., summary: #<RunSummary>, run_dir: "benchmark/runs/...", report_path: ".../report.md"
      # Output: nil
      def print_summary(summary:, run_dir:, report_path:)
    end

    class RunCommand
      # 串联参数校验、沙箱准备、Option A/B 串行执行、持久化与打印输出。
      # Input: options 哈希 — e.g., { target_name: "stub_agent", rule_id: "stabby_lambda_vs_lambda_keyword", timeout: 120 }
      # Output: RunSummary — e.g., #<RunSummary run_id: "20261217-090500-a1b2c3", flipped_rules: 0, evaluated_rules: 1>
      def call
    end
  end
end
```

### 单次 Trial 协作时序

```mermaid
sequenceDiagram
    participant RC as RunCommand
    participant SB as AntiLeakSandbox
    participant TR as TargetRunner
    participant FG as FunctionalGate
    participant RG as RubocopGrader
    participant RS as RunStore
    participant RP as RunPrinter

    RC->>SB: prepare(policy_text, task_prompt)
    RC->>TR: call(target, sandbox_dir, timeout)
    TR-->>RC: ExecutionResult
    alt timeout / exit != 0 / missing solution.rb
        RC->>RS: save_trial(status: agent_error)
    else solution.rb exists
        RC->>FG: call(rule_id, solution_path)
        FG-->>RC: GateResult
        alt Gate failed
            RC->>RS: save_trial(status: functional_fail)
        else Gate passed
            RC->>RG: call(solution_path, rubocop_config)
            RG-->>RC: GradeResult (pass / style_fail)
            RC->>RS: save_trial(status)
        end
    end
    RC->>RP: print_trial_progress(...)
```

### 目录与文件布局（As-Built）

- 源码：`lib/comprehension_code.rb`、`lib/comprehension_code/cli.rb`、`lib/comprehension_code/benchmark/{anti_leak_sandbox,cli,functional_gate,probe_catalog,rubocop_grader,run_command,run_printer,run_store,target_runner,targets_config}.rb`
- 静态门控规格：`benchmark/specs/{stabby_lambda_vs_lambda_keyword,block_delimiters_style}_spec.rb`
- 验收与单元测试：`spec/acceptance/benchmark_run_spec.rb`、`spec/unit/benchmark/{anti_leak_sandbox,functional_gate,probe_catalog,rubocop_grader,run_command,run_printer,run_store,target_runner,targets_config}_spec.rb`

## Rules & Edge Cases

<details>
<summary>Unchanged from Approved Design (v1)</summary>

### Core Invariants (Max 3–5)

- **沙箱防泄漏隔离**：每个 Trial 必须在仓库外的全新空临时目录执行，沙箱内仅允许存在 `POLICY.md` 与 `TASK.md`，绝不写入 Functional Gate 规格或 Grader 配置。
- **单一事实来源**：`POLICY.md` 文案与 RuboCop cop 配置必须在运行时按 `rule_id` 从 `data/rules/ruby_v1.yml` 动态解析，禁止在 `probes_ruby_v1.yml` 或业务代码中硬编码重复副本。
- **功能门控短路**：未通过静态 RSpec Functional Gate 的 `solution.rb` 必须判定为 `functional_fail`，绝不授予风格通过或计为 `style_fail`。
- **隔离 RuboCop 评分**：Compliance Grader 必须使用 `AllCops: DisabledByDefault: true` 的临时配置并显式传入 `--config`，防止继承仓库或用户全局 `.rubocop.yml`。
- **原子持久化与单 Trial 容错**：单个 Trial 的 `agent_error` 不得中断同批次其余 Trial；每个 Trial 的 JSON 与产物必须先写临时文件再原子重命名落盘。

### Product-Decision Edge Cases

| Scenario / Condition | Expected Behavior |
| --- | --- |
| 同一秒内连续启动两次 Benchmark Run | `run_id` 采用 `YYYYMMDD-HHMMSS-<6位随机hex>`，确保产物目录绝不冲突覆盖。 |
| `solution.rb` 存在语法错误（SyntaxError） | Functional Gate 加载失败，直接判定为 `functional_fail` 并短路，不进入 RuboCop Grader。 |
| 本切片中遇到非 `rubocop` grader 的 rule（如 `prism` / `human`） | 参数校验阶段或运行前直接报错提示本切片仅支持双向 `rubocop` Probe 并退出非 0（避免静默误判）。 |

</details>

## Assumptions & Trade-offs

<details>
<summary>Unchanged from Approved Design (v1)</summary>

### Assumptions

| Assumption (Defaulted To) | Alternative Considered | Impact if Wrong |
| --- | --- | --- |
| 静态 Functional Gate specs 通过环境变量 `SOLUTION_PATH` 定位沙箱内 `solution.rb` | 将 spec 复制到沙箱内执行 | 复制 spec 会破坏防泄漏原则；若后续需要多文件产物，需调整约定为目录环境变量。 |
| 默认配置路径为 `benchmark/targets.yml`、`data/rules/probes_ruby_v1.yml`、`benchmark/runs`（允许 CLI 选项覆盖以便测试） | 强制每次通过 CLI 参数传入所有路径 | 仅影响 CLI 默认参数定义，与 `specs.md` 约定一致，易调整。 |

### One-Way Door Trade-offs

| Decision | Chosen | Alternative | Rationale / Cost |
| --- | --- | --- | --- |
| Trial 与 Summary 持久化格式 | `benchmark/runs/<run_id>/trials/<rule>__<opt>__<n>.json` + `summary.json` | 单一全局 JSON 数组或 SQLite | 独立 JSON 文件支持原子写入，且为 Ticket 03 `--resume` 与 Ticket 04 `review` 奠定稳定磁盘契约。 |
| `ComprehensionCode::CLI` 子命令结构 | 新增 Thor 子命令 `benchmark`（`ComprehensionCode::Benchmark::CLI`）挂载 `run` | 顶层平铺 `benchmark_run` 命令 | 匹配 `specs.md` 外部契约 `comprehension-code benchmark run`，后续 Ticket 04 可直接扩展 `benchmark review`。 |
| 评分器抽象边界 | `RubocopGrader` 实现统一 `#call(solution_path:, ...)` 返回 `GradeResult(status:, failure_reason:)` | 在 `RunCommand` 内直接调用 `rubocop` CLI | 隔离语言与评分器实现，使 Ticket 02 (`PrismGrader`) 与 Ticket 04 (`HumanGrader`) 无需改动主流程。 |

</details>
