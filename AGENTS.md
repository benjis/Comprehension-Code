# AGENTS.md — `comprehension-code`

## 1. 项目定位

`comprehension-code` 是 `comprehension-workflow` 生态中负责 **Implementation（代码生成）阶段**的独立 Ruby CLI 工具。它通过一条单向编译流水线，将开发者的个人阅读偏好转化为 AI 生成前引导与生成后校验：

```text
RuleCatalog (YAML) ──▶ ProfileStore (个人档案) ──▶ Compilers (Policy MD + Linter Config) ──▶ CLI
```

## 2. 上下文读取顺序（Reading Order）

为避免无状态会话的信息断层并控制 Token 消耗，请按以下优先级按需读取文档：

1. **必读 — `docs/project_specification.md`**：建立全局外部契约认知（CLI 接口、YAML Schema、合并与报错边界）。
2. **必读 — `docs/tickets/ticket_<NN>_*.md`**：确认当前切片的 Scope、Acceptance Criteria 与 Out of Scope。
3. **按需查阅 — `docs/requirement_discovery.md`**：遇到命名不确定时查 **Glossary**（规范术语表）；对某项约束的原因有疑问时查 **ADRs**。
4. **按需查阅 — `.comprehension-workflow/implementation-slices/`**：仅在需要参考已完成切片的最终设计细节时读取。

## 3. 开发工作流与工具规范

- **切片开发流程**：严格遵循 `comprehension-workflow`——先输出 Design Draft 等待人工 Approve，再进入 TDD 实现与验证，禁止跳过设计直接写代码。
- **代码导航**：优先使用 `code-graph` 检索符号定义、调用关系与文件依赖，避免盲目全量扫描目录。
- **上下文精简**：优先使用 `lean-ctx` 按需读取相关代码片段，减少无关大文件进入上下文。
- **测试分层**：保持验收测试与单元测试分离；单元测试仅针对公开接口编写断言，不耦合私有实现细节。

## 4. 运行环境与验证门禁

- **Ruby 环境**：Ruby `3.4.13`（RVM gemset: `comprehension-code`）
- **顶层命名空间**：`ComprehensionCode`
- **提交前必跑门禁**（必须全绿）：
  ```bash
  bundle exec rspec
  bundle exec rubocop
  ```

## 5. 编码风格硬约束（v1 过渡规范）

> 待 Ticket 05 完成自举（Dogfooding）后，本节将替换为对 `~/.config/comprehension-workflow/policies/ruby_implementation_policy.md` 的直接引用。

- **互斥分支**：互斥业务结果使用显式 `if/else`，不用 Guard Clause / Early Return 截断互斥主逻辑。
- **正向判断**：禁止双重否定（如 `unless items.empty?`），统一使用正向谓词（如 `if items.any?`）与显式布尔判断。
- **小方法与清晰传参**：单个方法不超过 10 行；2 个及以上参数优先使用关键字参数；块级 `private` 统一置于类底部。
- **显式 Block 参数**：优先使用 `{ |item| item.id }` 而非 `&:id`，保持集合元素语义清晰可见。

<!-- lean-ctx -->
## lean-ctx

lean-ctx is active — the MCP tools replace native equivalents.
Full rules: LEAN-CTX.md (open on demand — do not auto-load).
<!-- /lean-ctx -->
