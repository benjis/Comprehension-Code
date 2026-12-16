# Specification: Probes Benchmark (Isolated Testing)

## Problem Statement

Developers using `Comprehension-Code` generate personal coding policies and linter configurations to steer AI coding agents toward code that matches their mental models. However, there is currently no objective way to verify whether a generated policy actually controls an **Agent Target**—or whether the agent merely falls back to its pre-trained default habits, ignores the policy wording, or relies on linter self-correction. Without an isolated, repeatable measurement mechanism, policy authors cannot tell which rules in the **Rule Catalog** are effective, which wordings need refinement, or how different **Agent Targets** compare in policy adherence.

## Solution

The **Probes Benchmark** is an isolated evaluation capability built into `Comprehension-Code` that tests every rule in the **Rule Catalog** symmetrically across both Option A and Option B using minimal, style-neutral **Probes**. Each **Trial** executes an **Agent Target** inside an out-of-repo **Anti-Leak Sandbox** in **Policy-Only Mode** (with an optional linter comparison toggle), validates behavioral correctness through a static **Functional Gate**, and evaluates style adherence through a deterministic **Compliance Grader** (with asynchronous human review for pure-semantic rules). By measuring **Flip Rate**—whether an **Agent Target** reliably satisfies both poles of a rule—the benchmark separates true policy controllability from default model bias.

## User Stories

1. As a policy author, I want to run all 40 Ruby **Probes** symmetrically across Option A and Option B against a named **Agent Target**, so that I can measure the **Flip Rate** of the **Rule Catalog**.
2. As a policy author, I want **Trials** to run in **Policy-Only Mode** by default inside an out-of-repo **Anti-Leak Sandbox**, so that I measure the true instructional strength of policy wording without linter self-healing or test-answer leakage.
3. As a benchmark operator, I want to optionally enable a linter comparison flag (`--with-rubocop`), so that I can quantify the incremental compliance gain of providing a single-rule linter configuration to the **Agent Target**.
4. As a benchmark operator, I want to configure multiple coding agent CLIs in a declarative targets configuration, so that I can compare different **Agent Targets** without modifying benchmark code.
5. As a benchmark operator, I want to filter a **Benchmark Run** by single rule or category and configure trial counts and timeouts, so that I can iterate quickly on weak policy wording without running the full suite.
6. As a benchmark operator, I want every **Trial** to persist its result and generated artifacts atomically and support resuming an interrupted **Benchmark Run** (including optionally retrying failed agent invocations), so that long batch runs are resilient to rate limits, timeouts, and interruptions.
7. As a benchmark operator, I want pure-semantic rules to be recorded as `pending_human` during batch execution and reviewed later via an interactive CLI command, so that unattended batch runs never block on human input while still producing complete final metrics.
8. As a policy author, I want every **Benchmark Run** to produce both a machine-readable summary and a human-readable Markdown report showing per-rule Option A/B pass rates, **Flip Rate**, and failure reasons, so that I can pinpoint ineffective policies and inspect the exact generated code.

## External Contracts & Technical Constraints

### External Interfaces & Contracts

- **CLI Commands & Exit Codes**:
  ```text
  comprehension-code benchmark run --target <name> [options]
    --rule <rule_id>       Run only a single Probe
    --category <id>        Run only Probes in a given category
    --trials <N>           Number of Trials per option (default: 1)
    --timeout <seconds>    Per-Trial agent timeout in seconds (default: 120)
    --with-rubocop         Inject an isolated single-rule .rubocop.yml into the sandbox
    --resume <run_id>      Resume an existing Benchmark Run, skipping completed Trials
    --retry-errors         When used with --resume, re-run Trials previously marked agent_error

  comprehension-code benchmark review <run_id>
    Interactively review all pending_human Trials (p: pass, f: fail, s: skip, q: quit)
    and regenerate the run's summary and Markdown report.
  ```
  - Exit code `0` when a **Benchmark Run** or review session completes normally (even if individual **Trials** end in `style_fail`, `functional_fail`, or `agent_error`).
  - Non-zero exit code for invalid CLI arguments, missing/invalid configuration, unknown target/rule/category, or `--resume` configuration mismatches.

- **Targets Configuration Schema**:
  Named **Agent Targets** are declared in YAML and invoked as non-interactive shell commands:
  ```yaml
  targets:
    codex:
      command: 'codex exec --full-auto "{{instruction}}"'
      env: {} # optional key-value environment overrides
  ```
  - Supported template placeholders: `{{instruction}}`, `{{workspace}}`, `{{policy_file}}`, `{{task_file}}`.
  - `{{instruction}}` must always be a short, shell-safe, single-line directive pointing the **Agent Target** to `TASK.md`, `POLICY.md`, and the required output file `solution.rb` (never raw multi-line prompt text, preventing shell escaping failures).
  - Target commands must operate non-interactively and exit upon completion.
  - The runner must launch the subprocess with its current working directory (`cwd`) set to the **Anti-Leak Sandbox**.

- **Anti-Leak Sandbox Contract**:
  - Every **Trial** executes in a fresh, empty system temporary directory outside the source repository.
  - In **Policy-Only Mode** (default), the sandbox contains only:
    - `POLICY.md`: the single target option's policy text, dynamically loaded from the **Rule Catalog** by `rule_id` (ADR-0005).
    - `TASK.md`: the zero-leak **Probe** prompt plus explicit instructions to write the implementation to `solution.rb` while following `POLICY.md`.
  - In `--with-rubocop` mode, the sandbox additionally contains a `.rubocop.yml` configured with `AllCops: DisabledByDefault: true` and only the active rule option's cop(s) enabled, and `TASK.md` informs the **Agent Target** that it may run `rubocop`.
  - Neither the **Functional Gate** specs nor the **Compliance Grader** check definitions are ever placed inside the sandbox.

- **Trial Status Taxonomy & Persistence Contract**:
  - Each **Trial** terminates in exactly one of five statuses:
    - `pass`: **Functional Gate** passed and **Compliance Grader** passed.
    - `style_fail`: **Functional Gate** passed, **Compliance Grader** failed.
    - `functional_fail`: **Functional Gate** failed (style is not credited).
    - `agent_error`: **Agent Target** timed out, exited non-zero, or failed to produce `solution.rb` (non-fatal to the batch run).
    - `pending_human`: **Functional Gate** passed, awaiting asynchronous human review.
  - Every **Trial** atomically persists its structured JSON result along with archived artifacts (`solution.rb` if produced, plus agent `stdout`/`stderr` logs) inside the **Benchmark Run** output directory.
  - Resuming a **Benchmark Run** locks the original run's target and `--with-rubocop` mode to prevent mixing experimental variables.

- **Report & Metrics Contract**:
  - Each **Benchmark Run** outputs `summary.json` (machine-readable) and `report.md` (human-readable Markdown table listing per-rule Option A pass rate, Option B pass rate, `Flipped` status, and failure reasons).
  - **Strict Flip Definition**: A rule is `Flipped = true` if and only if **both** Option A and Option B achieve a `100%` pass rate across all configured **Trials** (ADR-0001).
  - **Denominator Hygiene**: Unreviewed `pending_human` **Trials** are reported separately and excluded from Overall Pass Rate and **Flip Rate** denominators until resolved via `benchmark review`.

### Technical & Non-Functional Constraints

- **Runtime Environment**: Requires **Ruby >= 3.4** (for built-in `Prism` AST parsing and full runtime support for Ruby 3.4 `it` block parameter **Probes**).
- **Zero Extra Native Dependencies**: Deterministic AST grading must use Ruby's standard-library `Prism` parser rather than external native bindings such as `tree-sitter` (ADR-0004).
- **Single Source of Truth**: Runtime policy text and RuboCop cop configurations must be dynamically resolved from the **Rule Catalog** (`ruby_v1.yml`) by `rule_id`; the **Probe** catalog (`probes_ruby_v1.yml`) owns only prompts, contracts, and grader routing/check metadata (ADR-0005).
- **Isolated RuboCop Grading**: The RuboCop **Compliance Grader** must invoke RuboCop against a dynamically generated temporary config with `AllCops: DisabledByDefault: true`, enabling only the active option's cop(s), and pass `--config` explicitly to prevent inheriting repository-level configs or unrelated offenses.
- **Anti-Vacuous-Pass Composite Grading**: Options where RuboCop alone could produce a **Vacuous Pass** must pass both RuboCop (zero offenses) and a `Prism` AST existence check confirming the targeted construct was actually used (ADR-0004).
- **Serial Execution**: MVP **Benchmark Runs** execute strictly serially (one **Trial** at a time) to avoid CLI lock contention and API rate limits.
- **Agent-Only Execution**: Only shell-based **Agent Target** CLIs are supported; direct raw LLM HTTP API adapters are excluded (ADR-0002).
- **Language-Agnostic Boundary**: External contracts and grading abstractions must remain decoupled from Ruby-specific details so additional languages can be added in future versions without changing the runner workflow or report schema.

*(Note: Internal architecture, module boundaries, and implementation details are intentionally deferred to the Comprehension-Workflow Design phase.)*

## Verification Seams & Acceptance Boundaries

- **Primary Verification Seam**: The CLI surface (`comprehension-code benchmark run` and `comprehension-code benchmark review`) driven against stubbed/fake shell **Agent Target** scripts declared in a test `targets.yml`. Testing through this seam verifies end-to-end sandbox creation, policy injection, subprocess execution, timeout handling, **Functional Gate** execution, **Compliance Grader** evaluation, atomic persistence, `--resume` / `--retry-errors`, and report generation without mocking internal classes.
- **Secondary Verification Seam (Grader & Gate Contract)**: Direct contract verification of all 40 static RSpec **Functional Gate** specs and all 80 **Compliance Grader** checks against known-good Option A snippets, known-good Option B snippets, and known-bad/vacuous snippets to guarantee zero false positives or false negatives in the benchmark harness itself.
- **Key Edge Cases & Failure Modes to Cover**:
  - **Anti-Leak Isolation**: Verify the **Agent Target** subprocess `cwd` is outside the repository and contains only `TASK.md` and `POLICY.md` (plus isolated `.rubocop.yml` only when `--with-rubocop` is set).
  - **Functional Short-Circuit**: A `solution.rb` that follows the target style but fails the **Functional Gate** must be recorded as `functional_fail`, never `pass` or `style_fail`.
  - **Vacuous Pass Rejection**: A `solution.rb` that passes the **Functional Gate** and triggers zero RuboCop offenses by avoiding the target construct must be rejected as `style_fail` by the composite `Prism` check.
  - **Agent Failure Resilience**: A hanging **Agent Target** (exceeding `--timeout`), a non-zero exit code, or a missing `solution.rb` must be recorded as `agent_error` without aborting remaining **Trials**.
  - **Resume & Retry Integrity**: `--resume` must skip completed **Trials**, reject mismatched `--target` or `--with-rubocop` flags, and re-run `agent_error` **Trials** only when `--retry-errors` is supplied.
  - **Async Human Review**: `pending_human` **Trials** must be excluded from Pass Rate and **Flip Rate** denominators until resolved via `benchmark review`, after which `summary.json` and `report.md` must reflect the updated totals.

## Out of Scope

- **Integrated / Multi-Rule Macro-Tasks**: Evaluating instruction decay or rule interactions across large multi-rule tasks.
- **Direct Raw LLM HTTP API Calls**: Invoking model APIs without an agent harness (ADR-0002).
- **LLM-as-a-Judge**: Automated LLM grading for pure-semantic rules (ADR-0004).
- **Non-Ruby Language Implementations**: Implementing **Probes**, **Functional Gates**, or **Compliance Graders** for Python, TypeScript, or other languages in MVP.
- **Personal Profile Benchmarking**: Evaluating partial user preference profiles with `no_preference` gaps (ADR-0001).
- **Parallel Trial Execution**: Concurrent execution of multiple **Trials**.

## Further Notes

- **Global Agent Config Risk**: Even with an out-of-repo **Anti-Leak Sandbox**, some coding agent CLIs read user-level global instruction files (e.g., `~/.claude/CLAUDE.md`). Benchmark operators should use the optional `env` overrides in `targets.yml` (or clean agent profiles) to prevent global preferences from conflicting with `POLICY.md`.
- **Related Artifacts**:
  - Requirement Discovery, Glossary, and ADRs (`ADR-0001` through `ADR-0005`): `probes-benchmark-requirements.md`
  - Authoritative 40-rule Ruby **Rule Catalog**: `ruby_v1.yml`
  - 40-probe zero-leak dataset and contracts: `probes_ruby_v1.yml`
