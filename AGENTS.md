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
  bundle exec rspec
  bundle exec rubocop
  ```

<!-- lean-ctx -->
## lean-ctx

lean-ctx is active — the MCP tools replace native equivalents.
Full rules: LEAN-CTX.md (open on demand — do not auto-load).
<!-- /lean-ctx -->
