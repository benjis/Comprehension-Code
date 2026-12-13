# Comprehension-Code CLI (`onboard` / `export` / `status`)

- **Approved Design**: `v1`
- **Source Commit**: `c0145c200004a0f01753216b44deb4164a072842`

## Structural Delta

| Class / Module | Responsibility | Why Split / Adjusted |
| :--- | :--- | :--- |
| `ComprehensionCode::OnboardPrompter` | 渲染单条规则的 Option A/B 对比并循环读取/校验终端输入（`a`/`b`/`n`/`q`） | 从 `OnboardCommand` 拆出交互 I/O 职责，使 `OnboardCommand#initialize` 参数保持 $\le 5$ 且类长度 $\le 100$ 行 |
| `ComprehensionCode::CommandError` | 表示 CLI 参数冲突与未知 `rule_id` 等命令层错误 | 在 `onboard_command.rb` 中显式定义并由 `CLI.run` 统一捕获映射为退出码 `1` |

## Goal & Scope

引入 `Thor` 构建可执行命令行入口 `bin/comprehension-code`，组装 `RuleCatalog`、`ProfileStore`、`PolicyMarkdownCompiler` 与 `RubocopConfigCompiler`，提供 `status`、`export` 与 `onboard` 三个子命令，并完成本仓库的自举（Dogfooding）接入。本切片不引入其他编程语言题库，也不自动修改用户的 `AGENTS.md` 或外部项目的 `.rubocop.yml`。

## Usage

```text
# 1. 查看当前答题进度与产物路径
$ bundle exec bin/comprehension-code status
Total: 30 | Answered: 12 | No Preference: 3 | Pending: 15
...

# 2. 增量交互问答（每题即时原子落盘，支持 a / b / n / q）
$ bundle exec bin/comprehension-code onboard
$ bundle exec bin/comprehension-code onboard --all
$ bundle exec bin/comprehension-code onboard --rule mutually_exclusive_branches

# 3. 手动导出双产物（可选示例模式与自定义输出目录）
$ bundle exec bin/comprehension-code export
$ bundle exec bin/comprehension-code export --with-examples --out-dir ./tmp/policies

# 4. 错误路径（未知 rule_id、损坏的档案、RuboCop 合并冲突）
$ bundle exec bin/comprehension-code onboard --rule unknown_rule
Error: Unknown rule_id "unknown_rule" in ruby catalog.
# => exit status 1（无裸 Stack Trace）
```

## Sketch & Data

```mermaid
flowchart LR
  cli_entry["bin/comprehension-code"] --> thor_cli["ComprehensionCode::CLI.run"]
  thor_cli --> cmd_status["StatusCommand#call"]
  thor_cli --> cmd_export["ExportCommand#call"]
  thor_cli --> cmd_onboard["OnboardCommand#call"]
  cmd_status --> store_load["RuleCatalog.load + ProfileStore.load"]
  cmd_export --> compilers["PolicyMarkdownCompiler + RubocopConfigCompiler"]
  cmd_onboard --> prompter["OnboardPrompter#prompt"]
  prompter --> save_step["ProfileStore#record + ProfileStore#save"]
  save_step --> cmd_export
```

外部 CLI 选项与宿主挂载契约示例：

```yaml
# CLI 选项契约
# status  [--policies-dir DIR] [--catalog PATH]
# export  [--with-examples] [--out-dir DIR] [--policies-dir DIR] [--catalog PATH]
# onboard [--all] [--rule RULE_ID] [--policies-dir DIR] [--catalog PATH]

# 宿主项目 .rubocop.yml 挂载片段（由 export / onboard 完成后打印提示）
inherit_from:
  - ~/.config/comprehension-workflow/policies/.rubocop_personal.yml
```

核心领域模型骨架：

```ruby
module ComprehensionCode
  class CommandError < StandardError; end

  class CLI < Thor
    # 声明失败时以非零状态码退出
    def self.exit_on_failure?; end

    # 执行 CLI 并捕获已知领域异常，输出可读错误并返回退出码
    def self.run(argv, stderr: $stderr); end

    # 输出规则统计、分类进度与档案/产物文件路径
    def status; end

    # 触发双产物编译并输出宿主项目挂载指引
    def export; end

    # 执行交互式问答流程并在完成后自动触发导出
    def onboard; end
  end

  class StatusCommand
    # 注入目录、档案与输出流
    def initialize(catalog:, profile:, output: $stdout); end

    # 渲染并打印规则统计、分类进度与档案/产物文件路径
    def call; end
  end

  class ExportCommand
    # 注入编译器依赖与输出目标配置
    def initialize(catalog:, profile:, out_dir: nil, with_examples: false, output: $stdout); end

    # 编译 Policy Markdown 与 .rubocop_personal.yml，并打印挂载指引
    def call; end
  end

  class OnboardPrompter
    # 注入终端输入与输出流
    def initialize(input: $stdin, output: $stdout); end

    # 展示规则 Option A/B 对比并读取有效选择或 :quit
    def prompt(rule:, index:, total:); end

    # 输出提示信息
    def info(message); end
  end

  class OnboardCommand
    # 注入目录、档案、模式标志与交互提示器
    def initialize(catalog:, profile:, all: false, rule_id: nil, prompter: OnboardPrompter.new); end

    # 按增量、全量或单题模式推进问答，答完后自动调用 ExportCommand
    def call; end
  end
end
```

主要文件布局：

- `bin/comprehension-code`
- `lib/comprehension_code.rb`
- `lib/comprehension_code/cli.rb`
- `lib/comprehension_code/status_command.rb`
- `lib/comprehension_code/export_command.rb`
- `lib/comprehension_code/onboard_command.rb`
- `lib/comprehension_code/onboard_prompter.rb`
- `spec/acceptance/cli_spec.rb`
- `spec/unit/cli_spec.rb`
- `spec/unit/status_command_spec.rb`
- `spec/unit/export_command_spec.rb`
- `spec/unit/onboard_command_spec.rb`
- `spec/unit/onboard_prompter_spec.rb`

## Rules & Edge Cases

- **`onboard` 模式互斥与校验**：`--all` 与 `--rule RULE_ID` 同时传入时报错退出；`--rule RULE_ID` 若在 `catalog.find_rule(rule_id)` 中不存在，立即输出可读错误并以非零状态码退出。
- **增量空集处理**：默认增量模式下若 `profile.pending_rules(catalog:)` 为空，友好提示所有规则已作答并告知可使用 `--all` 或 `--rule RULE_ID`，不进入问答循环。
- **交互输入与即时落盘**：展示规则标题及 Option A / Option B 的 `label` 与 `code` 对比；仅接受 `a`、`b`、`n`（映射为 `"no_preference"`）、`q`（保存退出，不触发自动导出），大小写不敏感；非法输入或 EOF 时提示重输或安全退出；每次有效作答后立即调用 `profile.record` 与 `profile.save` 原子落盘。
- **自动导出与挂载指引**：正常完成全部待答/重答题或完成 `--rule` 单题修改后（至少完成目标集而非中途 `q` 退出），自动执行 `ExportCommand` 生成双产物并打印 `AGENTS.md` 引用路径与 `.rubocop.yml` 的 `inherit_from` 片段。
- **统一错误处理**：`CLI` 顶层捕获 `RuleCatalog::ValidationError`、`ProfileError`、`PolicyCompilationError`、`RubocopCompilationError`（含 `RubocopConfigConflictError`）及 CLI 参数冲突异常，输出 `Error: <message>` 至 `$stderr` 并以退出码 `1` 结束，不打印裸 Stack Trace。
- **编码与文件规范**：`bin/comprehension-code` 具备可执行权限（`chmod +x`）；`lib/` 下所有文件遵守方法 $\le 10$ 行、关键字参数、显式 `if/else` 与正向谓词等规范；不自动修改外部仓库文件。

## Trade-offs

- **Choose Thor + 独立 Command 对象 over 将逻辑直接写在 Thor 子命令方法中** because 将 `StatusCommand`、`ExportCommand`、`OnboardCommand` 拆为纯 Ruby 对象可注入 `input:` / `output:` 与 `base_dir:`，既满足方法 $\le 10$ 行约束，也让单元测试无需启动子进程即可验证交互流程与边界条件。
- **Choose 全局 `--policies-dir` + `export --out-dir` 显式区分 over 仅支持 `export --out-dir`** because `status` 与 `onboard` 同样需要读写 `ProfileStore` 目录，统一提供 `--policies-dir` 可保证测试隔离与多目录使用场景的一致性。
- **Choose 拆分 `OnboardPrompter` over 将提示/读取保留在 `OnboardCommand`** because 独立封装终端交互 I/O 使 `OnboardCommand#initialize` 参数数量保持在 5 个以内且类长度符合 RuboCop 约束。
