# Comprehension-Code

[English](README.md) · **简体中文**

> **这不是又一份代码风格规范（Style Guide）。**  
> AI 写出的代码应该去适应你的阅读习惯，而不是反过来让你去迁就一套陌生的社区惯用法。

**`comprehension-code`** 是一款面向 AI 辅助开发的个人代码理解编译器，也是 [Comprehension-Workflow](https://github.com/benjis/Comprehension-Workflow) 生态中负责 **Implementation（代码生成）阶段**的配套工具。

现在的 AI Coding Agent 写出能跑的代码并不难，难的是**让你一眼看懂**。它们默认遵循社区通用风格——比如用 Guard Clause 截断互斥主分支、嵌套倒装 `unless` 或各种紧凑语法糖——这些写法往往会拉高特定开发者的阅读与 Review 成本。

`comprehension-code` 通过一组简短的二选一代码对比问卷，把你读得最顺眼的写法沉淀下来，编译成**两层互补保障**：

1. **生成前引导（`ruby_implementation_policy.md`）**：极简、低 Token 占用的英文策略文件。在 AI 动笔前注入上下文，让它从第一行起就按你的心智模型写代码。
2. **生成后兜底（`.rubocop_personal.yml`）**：配套的 RuboCop 配置，在代码生成后用确定性 Linter 把关正确性与一致性——能用内置规则检查的直接强制执行（`builtin`），和个人偏好打架的社区默认规则自动放行（`partial`）。

*当前版本聚焦 **Ruby**（配套 RuboCop）。底层已将「语言无关的 Policy 编译」与「语言专属的 Linter 编译」解耦，方便后续平滑扩展其他语言。*

---

## 工作流一览

```text
[静态规则库]  data/rules/ruby_v1.yml                   （5 个维度、40 道二选一）
        │
        ▼  comprehension-code onboard（记录 a / b / no_preference）
[个人档案]    ~/.config/comprehension-workflow/policies/ruby_profile.yml
        │
        ▼  comprehension-code export（确定性编译）
        ├──▶ ruby_implementation_policy.md            （生成前：AI 引导策略）
        └──▶ .rubocop_personal.yml                    （生成后：RuboCop 校验配置）
```

> **绝不侵入你的仓库**：本工具不会自动修改你手写的 `AGENTS.md` 或项目原有的 `.rubocop.yml`，所有接入均通过显式引用按需开启。

---

## 环境要求与安装

- **Ruby**：`3.4.13`
- **Bundler**

```bash
git clone <your-repo-url>
cd comprehension-code
bundle install
```

---

## 使用方式

### 1. 建立个人阅读档案（`onboard`）

在终端逐题对比 Option A 与 Option B 的代码示例。每答完一题都会立即原子落盘，随时按 `q` 退出都不会丢进度，下次运行直接从断点继续。

```bash
# 默认增量模式（英文界面）：仅提问尚未作答的新题
bundle exec bin/comprehension-code onboard

# 使用中文交互界面答题（支持 en | zh，默认 en）
bundle exec bin/comprehension-code onboard --lang zh

# 重答全部 40 题
bundle exec bin/comprehension-code onboard --all

# 单独修改某一道规则的偏好
bundle exec bin/comprehension-code onboard --rule mutually_exclusive_branches
```

交互按键说明：
- `a` — 更喜欢 Option A
- `b` — 更喜欢 Option B
- `n` — 无所谓（记为 `no_preference`，导出时自动跳过）
- `q` — 保存当前进度并退出

答完目标题目后，工具会自动触发编译，一步生成两份产物。

> **双语答题，英文产物**：传入 `--lang zh` 仅对终端交互提示、分类标题与选项说明做中文化（由 `data/locales/ruby_v1_zh.yml` 提供）；落盘的 `ruby_profile.yml` 以及最终导出的 AI Policy 和 RuboCop 配置始终保持纯英文。

![交互式引导终端界面示例](docs/images/onboard-screenshot.png)

### 2. 手动重新导出（`export`）

随时基于当前保存的 `ruby_profile.yml` 重新编译 Policy 和 RuboCop 配置：

```bash
# 默认极简模式：每条规则仅 1 句精炼英文指令，省 Token 且不稀释模型注意力
bundle exec bin/comprehension-code export

# 示例模式：在每条指令下附上 Good / Bad 代码对比（适合遵循度较弱的模型）
bundle exec bin/comprehension-code export --with-examples

# 将产物导出到指定目录
bundle exec bin/comprehension-code export --out-dir ./tmp/policies
```

### 3. 查看答题进度（`status`）

查看总题数、已选偏好数、无偏好数、待答题数、各维度分布以及当前档案与产物路径：

```bash
bundle exec bin/comprehension-code status
```

### 全局可选参数

所有子命令均支持以下参数（便于多目录切换或测试隔离）：
- `--policies-dir DIR` — 覆盖默认的 `~/.config/comprehension-workflow/policies` 目录。
- `--catalog PATH` — 覆盖默认的 `data/rules/ruby_v1.yml` 题库路径。

---

## 接入到你的项目中

### 第一层：接入 AI Coding Agent（`AGENTS.md`）

在项目的 `AGENTS.md` 或 Agent 系统指令中引用生成的策略文件：

```markdown
## Implementation Policy
请遵循以下个人代码理解策略：
`~/.config/comprehension-workflow/policies/ruby_implementation_policy.md`
```

### 第二层：接入 RuboCop（`.rubocop.yml`）

在项目的 `.rubocop.yml` 中通过 `inherit_from` 引入个人配置：

```yaml
inherit_from:
  - ~/.config/comprehension-workflow/policies/.rubocop_personal.yml
```

生效优先级：`RuboCop 社区默认规则 < 个人偏好配置 < 项目自身的 .rubocop.yml`。

---

## Probes Benchmark 与跨模型兼容矩阵

`data/rules/ruby_v1.yml` 中的全部 40 条规则均通过隔离环境下的 **Probes Benchmark** 实证验证（`40 条规则 × Option A/B = 80 次独立 Policy-Only 试跑`）。每次试跑仅向 Agent 注入单条 `POLICY.md` 与中性题目提示词，生成后同时校验**功能正确性**（RSpec 契约测试）与**指令遵循度**（隔离 RuboCop、Prism AST 防空过检测或人工复核）。

### 已验证基准（Policy-Only 翻转率）

| Target | Agent Harness | Model | 模式 | 翻转通过率 | 完整报告 |
| --- | --- | --- | --- | --- | --- |
| `agy_hydrogen_medium` | Antigravity CLI (`agy`) | Gemini 4 Hydrogen (Medium) | `policy_only` | **40/40 (100.0%)** | [report.md](benchmark/runs/baseline_agy_hydrogen_medium/report.md) |
| `agy_sonnet_5_5_low` | Antigravity CLI (`agy`) | Claude Sonnet 5.5 (Low) | `policy_only` | **40/40 (100.0%)** | [report.md](benchmark/runs/baseline_agy_sonnet_5_5_low/report.md) |
| `dsh_deepseek_4_1` | DeepSeek Harness (`dsh` headless) | DeepSeek 4.1 (`deepseek-flash`, low) | `policy_only` | **40/40 (100.0%)** | [report.md](benchmark/runs/baseline_dsh_deepseek_4_1/report.md) |

### 运行 Benchmark 与跨 Harness 贡献

1. 将 `benchmark/targets.example.yml` 复制为 `benchmark/targets.yml`（已加入 `.gitignore`），配置本机 Harness CLI 路径。
2. 运行单题冒烟或全量 40 题评测：
   ```bash
   # 单条规则冒烟测试
   bundle exec bin/comprehension-code benchmark run --target agy_hydrogen_medium --rule stabby_lambda_vs_lambda_keyword

   # 全量 40 条规则评测
   bundle exec bin/comprehension-code benchmark run --target agy_hydrogen_medium --timeout 180
   ```
3. **修改 Policy 或适配新 Harness**：`benchmark/runs/baseline_*` 中保留了完整的 `trials/*.json`；修改某条 Policy 后，只需删除各 baseline 下受影响的 `<rule_id>__*.json` 并执行 `--resume baseline_<target>` 即可完成增量跨模型回归，无需重跑全部 80 条。完整协作规范见 `AGENTS.md`。

---

## 配套生态

`comprehension-code` 既可独立使用，也可无缝配合 **[Comprehension-Workflow](https://github.com/benjis/Comprehension-Workflow)** 运行——前者管住代码生成与校验的「最后一公里」，后者管住需求、设计与评审的完整闭环，让 AI 写出的代码从架构到每一行都清晰可控。

---

## 本地开发与验证

运行基准与单元测试：

```bash
bundle exec rspec spec/acceptance/benchmark_*.rb spec/unit/benchmark/
```

更多外部契约、统一术语表与架构决策记录请查阅：
- `docs/spec.md`
- `docs/requirement-discovery.md`
- `docs/tickets/`