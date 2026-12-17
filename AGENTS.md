# AGENTS.md

## 1. 项目定位

`comprehension-code` 是 `comprehension-workflow` 生态中负责 **Implementation（代码生成）阶段**的独立 Ruby CLI 工具。它通过一条单向编译流水线，将开发者的个人阅读偏好转化为 AI 生成前引导与生成后校验：

## 2. 开发工作流与工具规范

- **代码导航**：优先使用 `code-graph` 检索符号定义、调用关系与文件依赖，避免盲目全量扫描目录。
- **上下文精简**：优先使用 `lean-ctx` 按需读取相关代码片段，减少无关大文件进入上下文。

## 3. 运行环境与验证门禁

- **Ruby 环境**：Ruby `3.4.13`（RVM gemset: `comprehension-code`）
- **顶层命名空间**：`ComprehensionCode`
- **提交前必跑门禁**（必须全绿）：
  ```bash
  bundle exec rspec spec/acceptance/benchmark_*.rb spec/unit/benchmark/
  ```
- **代码风格**：本仓库不维护项目级 `.rubocop.yml`，代码风格直接遵循个人 Comprehension-Workflow Policy（`~/.config/comprehension-workflow/policies/ruby_implementation_policy.md`）。

## 4. Policy 变更与跨 Harness 回归流程（Probes Benchmark）

仓库中 `benchmark/runs/baseline_*` 保存了已验证达到 40/40（100% Flip Rate）的官方基准数据，支持通过 `--resume` 进行增量回归，无需每次重跑全部 80 个 trial。

### 场景 A：修改已有 Policy（`data/rules/ruby_v1.yml` / `data/rules/probes_ruby_v1.yml`）
1. 同步修改 `data/rules/ruby_v1.yml` 与 `data/rules/probes_ruby_v1.yml`（如有变更校验逻辑，同时更新 `benchmark/specs/` 或 `lib/comprehension_code/benchmark/`）。
2. 先运行本地契约测试确认无语法或判分回归：
   ```bash
   bundle exec rspec spec/acceptance/benchmark_catalog_contract_spec.rb spec/unit/benchmark/
   ```
3. 在**每一个**已发布的 `benchmark/runs/baseline_*/` 目录中，仅删除受影响规则对应的 trial 文件：
   ```bash
   rm -f benchmark/runs/baseline_*/trials/<rule_id>__a__1.json \
         benchmark/runs/baseline_*/trials/<rule_id>__b__1.json
   ```
4. 对每个已支持的 target 执行增量续跑（仅重跑被删除的 trial，并自动重算 `summary.json` 与 `report.md`）：
   ```bash
   bundle exec bin/comprehension-code benchmark run \
     --target <target_name> \
     --resume baseline_<target_name> \
     --timeout 180
   ```
5. 确认所有 baseline 的 Flip Rate 均恢复 **40/40 (100.0%)** 后，清理新增的 `artifacts/*/*.log` 再提交。
6. 运行 `bundle exec bin/comprehension-code export` 同步更新本地个人 Policy 产物。

### 场景 B：接入新的 Harness + Model
1. 复制 `benchmark/targets.example.yml` 为 `benchmark/targets.yml`（已 gitignore），配置新 target。
2. 对新 target 执行全量 40 题测试：
   ```bash
   bundle exec bin/comprehension-code benchmark run --target <new_target> --timeout 180
   ```
3. 如新 target 暴露出某条 Policy 指令不清晰，按「场景 A」修改 Policy，并在**所有已有 baseline** 与**新 target** 上均验证 100% 通过。
4. 全部通过后，将新 run 目录重命名为 `benchmark/runs/baseline_<new_target>/`，同步 `run_id`，删除 `artifacts/*/*.log`，并更新 `README.md` / `README.zh-CN.md` 的兼容矩阵。

<!-- lean-ctx -->
## lean-ctx

lean-ctx is active — the MCP tools replace native equivalents.
Full rules: LEAN-CTX.md (open on demand — do not auto-load).
<!-- /lean-ctx -->
