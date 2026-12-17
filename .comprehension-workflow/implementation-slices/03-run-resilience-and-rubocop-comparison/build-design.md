# 03: Run Resilience, Filtering, Multi-Trial & --with-rubocop Comparison

- **Approved Design**: `v1`
- **Source Commit**: `113fa9ffa4179806cd2e08bfb429f2bc5ef8ab38`

## Structural Delta

| Component | Status | Responsibility | Delta Rationale |
| --- | --- | --- | --- |
| `ComprehensionCode::Benchmark::RunPlanner` | 🔵 Added | 负责参数校验、分类/单规则解析、`--resume` 变量锁定校验以及全部预检通过后的 `run.json` 持久化 | 从 `RunCommand` 剥离计划与校验职责，保持 `RunCommand` 精简并确保失败预检不会在磁盘残留空目录 |
| `ComprehensionCode::Benchmark::TrialExecutor` | 🔵 Added | 负责单个 `(probe, rule, option, trial)` 槽位的沙箱准备、目标执行、Functional Gate、Compliance Grader 与原子持久化 | 将单次 Trial 执行细节从批量槽位调度中解耦，避免 `RunCommand` 膨胀 |
| `ComprehensionCode::Benchmark::RunSummary` | 🟡 Modified | 新增 `#to_markdown` 承担报告 Markdown 渲染 | 从 `RunStore` 移出文本渲染逻辑，使 `RunStore` 专注磁盘读写与 `run.json`/trial 加载 |
| `ProbeCatalog` / `AntiLeakSandbox` / `RubocopGrader` / `RunStore` / `RunPrinter` / `Benchmark::CLI` | 🟢 As Designed | 按批准设计扩展分类过滤、隔离 `.rubocop.yml` 注入、清单读写、多 Trial 打印与 CLI 参数 | 外部契约与批准设计完全一致 |

```diff
--- a/v1.md (Approved Skeleton)
+++ b/build-design.md (As-Built Commit 113fa9ffa4179806cd2e08bfb429f2bc5ef8ab38)
@@ -1,6 +1,14 @@
+    class RunPlanner
+      def plan!
+    end
+
+    class TrialExecutor
+      def call(probe:, rule:, option:, trial:, store:)
+    end
+
     class RunCommand
       def call # delegates planning to RunPlanner and slot execution to TrialExecutor
     end
```

## Verification & Coverage

| Requirement / Rule | Status | Test Evidence / Gap |
| --- | --- | --- |
| `BR-001` (`--category` 过滤与未知分类快速失败) | ✅ Tested | [benchmark_resilience_and_rubocop_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/acceptance/benchmark_resilience_and_rubocop_spec.rb) (`AT-001`), [probe_catalog_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/unit/benchmark/probe_catalog_spec.rb) |
| `BR-002` (`--trials N` 串行多 Trial 与严格 100% 双极 Flip Rate) | ✅ Tested | [benchmark_resilience_and_rubocop_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/acceptance/benchmark_resilience_and_rubocop_spec.rb) (`AT-002`) |
| `BR-003` (启动时原子写入 `run.json` 运行清单) | ✅ Tested | [benchmark_resilience_and_rubocop_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/acceptance/benchmark_resilience_and_rubocop_spec.rb) (`AT-003`), [run_store_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/unit/benchmark/run_store_spec.rb), [run_planner_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/unit/benchmark/run_planner_spec.rb) |
| `BR-004` (`--resume` 变量锁定校验、跳过已完成槽位与报告重建) | ✅ Tested | [benchmark_resilience_and_rubocop_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/acceptance/benchmark_resilience_and_rubocop_spec.rb) (`AT-003`) |
| `BR-005` (`--resume --retry-errors` 仅重跑 `agent_error` 并跳过其他终态) | ✅ Tested | [benchmark_resilience_and_rubocop_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/acceptance/benchmark_resilience_and_rubocop_spec.rb) (`AT-003`) |
| `BR-006` (`--with-rubocop` 隔离 `.rubocop.yml` 注入与 `TASK.md` 提示，Policy-Only 无 `.rubocop.yml`) | ✅ Tested | [benchmark_resilience_and_rubocop_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/acceptance/benchmark_resilience_and_rubocop_spec.rb) (`AT-004`), [anti_leak_sandbox_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/unit/benchmark/anti_leak_sandbox_spec.rb), [trial_executor_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/unit/benchmark/trial_executor_spec.rb) |
| `BR-007` (互斥 `--rule`/`--category`、无 `--resume` 的 `--retry-errors` 及非法 `--trials` 快速失败) | ✅ Tested | [benchmark_resilience_and_rubocop_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/acceptance/benchmark_resilience_and_rubocop_spec.rb) (`AT-005`), [run_planner_spec.rb](file:///Users/benjis/Sources/Comprehension-Code/spec/unit/benchmark/run_planner_spec.rb) |

## Goal & Scope

<details>
<summary>Unchanged from Approved Design (v1)</summary>

本切片为 `comprehension-code benchmark run` 补齐完整的批量实验控制与容错能力：支持按 `--category` 过滤 Probe、通过 `--trials N` 串行重复多次并按严格 100% 双极通过率计算 **Flip Rate**、通过 `--resume <run_id>`（锁定原运行的 target 与模式）及 `--retry-errors` 断点续跑并重新生成报告，以及通过 `--with-rubocop` 向沙箱注入隔离单规则 `.rubocop.yml` 并在 `TASK.md` 中提示 Agent 可运行 `rubocop` 以开展对照实验。

</details>

## Usage

<details>
<summary>Unchanged from Approved Design (v1)</summary>

```text
$ bundle exec comprehension-code benchmark run \
    --target stub_agent \
    --category functional_and_block_idioms \
    --trials 2 \
    --with-rubocop
# Exit code: 0
```

```text
$ bundle exec comprehension-code benchmark run \
    --target stub_agent \
    --resume 20261217-112000-a1b2c3 \
    --retry-errors
# Exit code: 0
```

</details>

## Sketch & Data

### 核心领域对象与协作骨架（As-Built）

```ruby
module ComprehensionCode
  module Benchmark
    class RunPlanner
      # 校验 CLI 标志、解析新建或续跑状态、校验全部 Probe 与静态 spec，并在新建模式下原子写入 run.json。
      # Input: options, paths, grader — e.g., options: { target_name: "stub", category_id: "control_flow_and_branching", trials: 2 }
      # Output: 执行上下文哈希（含 run_id, store, target, probes, rules, trials_n, existing, gate） — e.g., { run_id: "20261217-112000-a1b2c3", trials_n: 2, ... }
      def plan!
    end

    class TrialExecutor
      # 执行单个 (probe, rule, option, trial) 槽位：准备沙箱（含可选 .rubocop.yml）、运行 Agent、门控、评分并原子保存。
      # Input: probe, rule, option, trial, store — e.g., probe: Probe("stabby_lambda_vs_lambda_keyword"), option: "a", trial: 2
      # Output: TrialResult — e.g., TrialResult(rule_id: "stabby_lambda_vs_lambda_keyword", option: "a", trial: 2, status: "pass")
      def call(probe:, rule:, option:, trial:, store:)
    end

    class RunStore
      # 原子持久化与读取 run.json 清单及已完成的 trials/*.json。
      # Input: manifest 哈希 — e.g., { run_id: "20261217-112000-a1b2c3", target: "stub", with_rubocop: false, trials: 2, rule_ids: [...] }
      # Output: run.json 路径 / 清单哈希 / { [rule_id, option, trial] => TrialResult }
      def save_manifest(manifest)
      def load_manifest!
      def load_trials
    end

    class RunCommand
      # 委托 RunPlanner 完成校验与计划，按串行槽位跳过或调用 TrialExecutor，并输出最终报告。
      # Input: options 哈希 — e.g., { target_name: "stub", resume_run_id: "20261217-112000-a1b2c3", retry_errors: true }
      # Output: RunSummary — e.g., #<RunSummary run_id: "20261217-112000-a1b2c3", flipped_rules: 1>
      def call
    end
  end
end
```

### 目录与文件布局（As-Built）

- 源码：`lib/comprehension_code.rb`、`lib/comprehension_code/benchmark/{anti_leak_sandbox,cli,probe_catalog,rubocop_grader,run_command,run_planner,run_printer,run_store,trial_executor}.rb`
- 验收与单元测试：`spec/acceptance/benchmark_resilience_and_rubocop_spec.rb`、`spec/unit/benchmark/{anti_leak_sandbox,probe_catalog,run_planner,run_store,trial_executor}_spec.rb`

## Rules & Edge Cases

<details>
<summary>Unchanged from Approved Design (v1)</summary>

- **实验变量锁定**：`--resume <run_id>` 严格校验 `--target` 与 `--with-rubocop` 与原运行 `run.json` 一致。
- **沙箱模式隔离**：未传入 `--with-rubocop` 时绝不生成 `.rubocop.yml`；传入时生成 `DisabledByDefault: true` 的隔离 `.rubocop.yml` 并在 `TASK.md` 提示可运行 `rubocop`。
- **严格 Flip 定义**：`--trials N` 时仅在 Option A（`N/N`）与 Option B（`N/N`）均 100% `pass` 时标记 `flipped = true`。
- **续跑幂等与选择性重试**：`--resume` 跳过所有已有终态 Trial，仅搭配 `--retry-errors` 时重跑 `agent_error`。

</details>

## Assumptions & Trade-offs

<details>
<summary>Unchanged from Approved Design (v1)</summary>

- `benchmark/runs/<run_id>/run.json` 在全部预检通过后原子写入，作为中断恢复的权威元数据清单。
- `--with-rubocop` 沙箱配置复用 `RubocopGrader.build_isolated_config`，保证与评分器配置 100% 同源。

</details>
