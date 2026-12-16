# `comprehension-code` Requirement Discovery

本文档沉淀 `comprehension-code` 在需求发现阶段拍板的核心方向、统一领域词汇（Glossary）以及关键架构决策（ADRs），用于跨会话对齐“为什么这样设计”，避免后续迭代中出现术语漂移或重复推翻已决方案。

---

## 1. Requirement Summary（需求与定位摘要）

- **核心问题**：AI Coding Agent 生成的 Ruby 代码虽然功能正确，但默认遵循社区风格指南（Community Style Guide），常引入对特定开发者而言的阅读理解障碍（Comprehension Barrier，例如用 Guard Clause 截断互斥主逻辑、双重否定、隐式 truthy/falsy 等）。
- **核心解法（Pre-stage + Post-stage 闭环）**：
  - **Pre-stage（生成前引导）**：通过极简英文指令（`<language>_implementation_policy.md`）在生成代码前注入上下文，引导 LLM 一次写出符合个人心智模型的代码。
  - **Post-stage（生成后确定性校验）**：通过配套的 `.rubocop_personal.yml` 在生成后自动校验，能强制的强制，会打架的放行。
- **生态定位**：既是独立的 Ruby CLI 工具，也是 `comprehension-workflow` 生态中专门负责 **Implementation（代码生成）阶段**的子项目。
- **v1 范围边界**：
  - **In Scope**：5 维度 30 题 Ruby 规则库、按语言隔离的全局答题档案、增量未答题计算、双产物编译导出、Thor CLI 交互。
  - **Out of Scope**：自动化 LLM 评测 Runner、自定义 AST RuboCop Cop、全量社区 Ruby Style Guide 审计、非 Ruby 语言题库（结构上预留扩展位，v1 不实现）。

---

## 2. Domain Glossary（统一领域词汇表）

所有设计文档、代码命名与测试断言应严格使用以下规范术语，避免混用同义词：

| Canonical Term（规范术语） | 含义 | Avoid（避免使用） |
| :--- | :--- | :--- |
| **Rule Catalog** (`RuleCatalog`) | 静态只读的 YAML 风格题库（如 `data/rules/ruby_v1.yml`），单源真相。 | Rule DB, Question List, Config Schema |
| **Category** (`Category`) | 规则库中的正交风格维度（v1 共 5 个维度）。 | Dimension, Group, Section |
| **Rule** (`Rule`) | 单道二选一风格题，包含唯一 `rule_id` 及 `a`/`b` 两个 `RuleOption`。 | Question, Policy Item, Preference |
| **Personal Profile** (`ProfileStore`) | 用户的全局答题记录文件（`<language>_profile.yml`），记录 `rule_id => choice`。 | User Config, Settings, State File |
| **Choice** | 用户对单道题的回答，仅允许 `"a"`、`"b"`、`"no_preference"`。 | Answer Option, Selection, Skip |
| **Pending Rules** | 对比 `RuleCatalog` 与 `ProfileStore` 后尚未作答的规则列表（用于增量问答）。 | Unanswered Questions, Diff Rules |
| **Orphaned Answer** | 存在于 `profile.yml` 中、但已从新版 `RuleCatalog` 移除的历史 `rule_id` 记录。 | Stale Entry, Invalid Rule |
| **Pre-stage Policy** | 导出给 AI Agent 阅读的 Markdown 指令文件（`<language>_implementation_policy.md`）。 | Prompt File, AI Rules, Style Guide |
| **Post-stage Linter Config** | 导出给 RuboCop 使用的个人覆盖配置文件（`.rubocop_personal.yml`）。 | Lint Rules, RuboCop Override |

---

## 3. Architecture Decision Records（ADRs）

### ADR-001：单源真相的原子化 YAML 规则库
- **背景**：一条风格偏好同时服务于三个地方：CLI 问卷展示、Pre-stage Markdown 导出、Post-stage RuboCop 配置生成。
- **决策**：所有规则以 `rule_id` 为主键维护在单一静态 YAML 文件中（`data/rules/ruby_v1.yml`），同一条目内绑定 `label`、`policy`、`code` 与 `rubocop` 映射。
- **权衡**：新增或修改规则只需改一处，彻底消除文档、问卷与 Linter 配置三者漂移的风险；代价是加载层需要做严格的 Schema 校验以防止静态数据写错。

### ADR-002：RuboCop 映射采用三态模式（`builtin` / `partial` / `policy_only`）
- **背景**：个人阅读偏好与 RuboCop 社区内置规则的能力范围并不完全重合。
- **决策**：每个选项的 `rubocop.mode` 严格限定为三种模式：
  - `builtin`：RuboCop 原生支持，写入 `.rubocop_personal.yml` 主动强制执行（`cops` 必非空）。
  - `partial`：与 RuboCop 默认规则冲突但无原生反向 Cop，写入配置关闭冲突 Cop 放行（`cops` 必非空），正向引导靠 Pre-stage Policy。
  - `policy_only`：纯语义习惯，不与 RuboCop 冲突也无法用内置 Cop 检查，导出 `.rubocop_personal.yml` 时跳过（`cops` 必为 `{}`）。
- **权衡**：v1 无需编写高成本的自定义 AST Cop 即可实现“零冲突 + 尽量强制”；未来 v2 升级自定义 Cop 时只需平滑演进 `partial` 项。

### ADR-003：非侵入式集成（绝不修改用户手写文件）
- **背景**：工具产出的 Policy 和 RuboCop 配置需要挂载到具体业务仓库中生效。
- **决策**：本工具只负责生成独立产物文件，**绝不**直接改写用户的 `AGENTS.md` 或项目 `.rubocop.yml`。由用户按需通过 `AGENTS.md` 引用和 `.rubocop.yml` 的 `inherit_from` 显式接入（优先级：`Community Defaults < Personal Policy < Project .rubocop.yml`）。
- **权衡**：多了一步一次性的手动挂载，但换来绝对安全——重跑 `export` 永远不会破坏用户手写的项目配置。

### ADR-004：按语言隔离全局档案与 Policy 文件
- **背景**：v1 只做 Ruby，但底层流水线天然适用于 Python 等其他语言。
- **决策**：全局目录 `~/.config/comprehension-workflow/policies/` 下的档案与 Policy 文件统一带语言前缀（`<language>_profile.yml`、`<language>_implementation_policy.md`），而不是单一的 `profile.yml`。
- **权衡**：`ProfileStore.load` 需显式传入 `language:`，换来未来扩展多语言时零存储冲突、零迁移成本。

### ADR-005：Pre-stage Policy 默认采用 Minimal 纯文字模式
- **背景**：将 30 条规则的 Good/Bad 代码示例全部塞进 Prompt 会消耗大量 Token，并稀释强模型对单条规则的注意力。
- **决策**：`export` 默认输出 `minimal` 模式（每条规则仅 1 句精炼英文 `policy`）；YAML 中依然保留 `code` 供 CLI 问答对比使用，并提供 `--with-examples` 开关按需导出带代码示例的版本。
- **权衡**：默认上下文占用极低；遇到遵循度较弱的模型时可随时切换带示例模式。

### ADR-006：档案持久化采用“缺失初始化、损坏快速失败、原子写入、孤儿容错”
- **背景**：`ruby_profile.yml` 是用户逐题作答积累的个人状态，且允许人类用编辑器手动微调。
- **决策**：
  1. 文件不存在时返回空档案（不创建目录/文件）；文件存在但语法或 Schema 损坏时立即抛 `ProfileError`（Fail-Fast），绝不静默覆盖。
  2. `save` 时采用“同目录临时文件 + `File.rename`”原子落盘，并写入 ISO 8601 `updated_at`（`load` 时允许 `updated_at` 缺失以方便手改）。
  3. 题库删除旧规则后，档案中残留的孤儿 `rule_id` 予以保留不报错，仅在增量计算和导出时忽略。
- **权衡**：实现略多几行防御逻辑，但彻底保护了用户的历史答题数据。