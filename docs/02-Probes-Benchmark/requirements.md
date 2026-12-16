# Probes Benchmark (Isolated Testing) — Requirement Discovery

## 1. Requirement Decisions & Summary

### Product Vision & Goal
The **Probes Benchmark** is an isolated evaluation framework built inside `Comprehension-Code` to measure whether generated coding policies actually steer an **Agent Target** (an LLM plus its coding harness as a single unit) to produce code matching a developer's comprehension preferences. By testing both poles (Option A and Option B) of every rule in the **Rule Catalog** on minimal, zero-leak micro-tasks, it separates genuine policy controllability (**Flip Rate**) from the model's pre-existing default habits.

### Scope & Core Capabilities

**Explicitly In Scope (MVP)**
- **Isolated Micro-Probes (40 Rules × 2 Options = 80 Cases)**: Full symmetric A/B testing of all 40 production Ruby rules in `data/rules/ruby_v1.yml` using the zero-leak prompts and contracts in `probes_ruby_v1.yml`.
- **Agent-Only Execution**: Running real coding agent CLIs (e.g., `codex`, `claude`, `opencode`, `agy`) configured in `benchmark/targets.yml` inside isolated, out-of-repo temporary workspaces.
- **Two-Layer Evaluation**:
  1. **Functional Gate**: 40 pre-authored, static RSpec files committed to the repository to verify functional correctness before grading style.
  2. **Compliance Grader**: Hybrid deterministic grading using isolated RuboCop, Ruby `Prism` AST checks (including composite RuboCop + Prism checks to prevent vacuous passes), and asynchronous human verification for the 2 pure-semantic rules (4 options).
- **Controlled Experiment Modes**: Default **Policy-Only Mode** (no `.rubocop.yml` given to the agent), plus an optional `--with-rubocop` toggle to measure the incremental effect of linter self-healing.
- **Resilient Batch Execution & Reporting**: Serial execution, atomic per-trial JSON persistence, `--resume`, filtering (`--rule`, `--category`), configurable `--trials N` and `--timeout`, interactive human review capture, and machine/human-readable reports (`summary.json` and `report.md`).
- **Language-Agnostic Architecture Boundary**: Clean `Grader` and catalog abstractions so future languages (e.g., Python, TypeScript) can plug in without redesigning the runner or report schema.

**Explicitly Out of Scope (MVP)**
- **Integrated / Multi-Rule Macro-Tasks**: Evaluating instruction decay and rule interactions across large files is deferred until isolated policy effectiveness is validated.
- **Direct Raw LLM HTTP API Calls**: Benchmarking naked model APIs without an agent harness is excluded.
- **LLM-as-a-Judge**: Pure-semantic rules rely on asynchronous human verification rather than automated LLM grading.
- **Multi-Language Implementations**: Only Ruby is implemented in MVP.
- **Personal Profile Benchmarking**: Testing a user's partial profile (with `no_preference` gaps) is excluded; the benchmark evaluates the entire rule catalog symmetrically.
- **Parallel Execution**: MVP runs strictly serially to avoid CLI lock contention and API rate limits.

### Settled Requirement Decisions

#### A. Repository Structure & Single Source of Truth
- **Repository Placement (Q1)**: Lives inside the `Comprehension-Code` repository under an isolated namespace (`lib/comprehension_code/benchmark/` and `benchmark/`) to share `RuleCatalog` and policy compilation while remaining cleanly extractable later.
- **Single Source of Truth (Q12)**: At runtime, the runner dynamically reads policy text and RuboCop cop configurations from `data/rules/ruby_v1.yml` by `rule_id`. `probes_ruby_v1.yml` exclusively owns the zero-leak `prompt`, functional `contract`, grader routing, and Prism/human check specifications.

#### B. Agent Target & Sandbox Isolation
- **Agent CLI Adapter Only (Q2, Q13)**: Supports coding agent CLIs exclusively, configured via named entries in `benchmark/targets.yml` (selected with `--target <name>`). Command templates support placeholders (`{{instruction}}`, `{{workspace}}`, `{{policy_file}}`, `{{task_file}}`).
- **Anti-Leak Sandbox (Q7, Q13)**: Every **Trial** executes in a fresh, empty system temporary directory outside the main repository (e.g., via `Dir.mktmpdir`) so search-capable agents cannot inspect `benchmark/specs/` or `probes_ruby_v1.yml`.
- **Workspace Injection Contract (Q7)**: The runner writes `POLICY.md` (containing only the single target option's policy) and `TASK.md` (containing the zero-leak `prompt` plus explicit instructions to write the implementation to `solution.rb` while following `POLICY.md`).
- **Policy-Only vs. Linter Comparison (Q3, Q14)**: Default mode injects only `POLICY.md` and `TASK.md`. When `--with-rubocop` is passed, the runner also writes a single-rule isolated `.rubocop.yml` (`AllCops: DisabledByDefault: true`) into the sandbox and informs the agent in `TASK.md` that it may run `rubocop`.

#### C. Functional Gate & Compliance Grading
- **Static Functional Gate (Q4)**: All 40 probes have pre-authored, static RSpec files (`benchmark/specs/<rule_id>_spec.rb`) derived from `probes_ruby_v1.yml` contracts and committed to the repository. Functional failure short-circuits style grading.
- **Isolated RuboCop Grading (Q8)**: RuboCop grading dynamically generates a temporary config with `AllCops: DisabledByDefault: true`, enabling only the 1–2 cops associated with the active rule option, and passes `--config <temp_config>` to prevent project-level config inheritance or unrelated offenses.
- **Composite Grading Against Vacuous Passes (Q9)**: Rules where RuboCop alone could pass vacuously (e.g., reporting 0 offenses when the agent avoided the target construct) run RuboCop followed by a `Prism` AST existence check; both must pass for `pass`.
- **Asynchronous Human Verification (Q5)**: The 2 pure-semantic rules (4 options) never block batch execution. The runner saves `solution.rb` and records `pending_human`; a separate interactive review command later displays the code and `check` criteria so a human can record pass/fail and regenerate final metrics.

#### D. Execution Lifecycle, Status Taxonomy & Reporting
- **Serial Execution & Resumability (Q6, Q14)**: MVP runs serially (1 trial at a time). Each **Benchmark Run** writes to `benchmark/runs/<run_id>/`, atomically persisting a JSON result after each `(rule_id, option, trial)`. Supports `--resume <run_id>`, `--rule <rule_id>`, `--category <id>`, `--trials N` (default `1`), and `--timeout <seconds>` (default `120`).
- **Five Terminal Statuses (Q10)**: Every trial ends in exactly one of:
  1. `pass` — Functional Gate passed and Compliance Grader passed.
  2. `style_fail` — Functional Gate passed, Compliance Grader failed.
  3. `functional_fail` — RSpec Functional Gate failed (style not credited).
  4. `agent_error` — Agent timed out, exited non-zero, or failed to produce `solution.rb` (non-fatal to the batch run).
  5. `pending_human` — Functional Gate passed, awaiting asynchronous human review.
- **Metrics & Reports (Q11)**: Each run produces `summary.json` and `report.md` (with per-rule Option A pass rate, Option B pass rate, `Flipped` status, and failure reasons).
  - **Strict Flip Definition**: A rule is `Flipped = true` only when **both** Option A and Option B achieve a `100%` pass rate across all configured trials.
  - **Denominator Hygiene**: Unreviewed `pending_human` items are reported separately and excluded from Pass Rate and Flip Rate denominators until resolved.

---

## 2. Glossary

This glossary defines the core domain concepts of the **Probes Benchmark** context, which exists to measure how reliably coding policies control the style of code produced by AI coding agents.

**Agent Target**:
A specific combination of an LLM and its coding agent harness treated as a single, indivisible system under test.
_Avoid_: Model, LLM, Harness, Runner

**Rule Catalog**:
The authoritative collection of binary-choice comprehension rules defining Option A and Option B policies and their associated linter rules.
_Avoid_: Questionnaire, Style guide, Rule config

**Probe**:
A minimal, style-neutral coding task paired with a behavioral specification designed to test both poles of a single rule from the **Rule Catalog** in isolation.
_Avoid_: Test case, Prompt, Exercise, Benchmark task

**Trial**:
A single isolated execution of an **Agent Target** on one option (A or B) of one **Probe**, resulting in one terminal outcome.
_Avoid_: Run, Attempt, Invocation, Sample

**Benchmark Run**:
A persisted, resumable batch execution of one or more **Trials** against a single **Agent Target** under a fixed configuration.
_Avoid_: Session, Job, Suite, Batch

**Anti-Leak Sandbox**:
An ephemeral, empty directory outside the source repository where a **Trial** executes so the **Agent Target** cannot discover test specs or grading criteria.
_Avoid_: Workspace, Temp folder, Container

**Policy-Only Mode**:
The default evaluation mode in which an **Agent Target** receives only the natural-language policy instruction without access to automated linter configurations for self-correction.
_Avoid_: Pure mode, No-linter mode, Baseline mode

**Functional Gate**:
The deterministic behavioral test suite that a **Trial** output must pass before its style compliance is evaluated.
_Avoid_: Unit test, Contract check, Correctness test

**Compliance Grader**:
The deterministic or human evaluation mechanism that determines whether code passing the **Functional Gate** adheres to the target option's style rule.
_Avoid_: Linter, Validator, Evaluator, Judge

**Vacuous Pass**:
A false compliance success in which a linter reports zero violations only because the generated code avoided using the targeted language construct altogether.
_Avoid_: False positive, Fake pass, Silent pass

**Flip Rate**:
The proportion of evaluated rules in a **Benchmark Run** where an **Agent Target** achieves a 100% pass rate on both Option A and Option B, proving policy controllability rather than default bias.
_Avoid_: Accuracy, Pass rate, Compliance score

---

## 3. Key Decision Records (ADRs)

### ADR-0001: Evaluate All Catalog Rules Symmetrically (Flip Rate) Rather Than User Profiles

Evaluating a single user's exported profile leaves unanswered (`no_preference`) rules untested and cannot distinguish whether an agent followed a policy or merely fell back to its pre-trained default habit. We decided to benchmark all 40 rules symmetrically across both Option A and Option B and make **Flip Rate** (strict 100% pass on both poles) the primary metric. This ensures the benchmark validates the controllability of the **Rule Catalog** itself before any user-specific or multi-rule testing is attempted.

### ADR-0002: Support Agent CLI Targets Exclusively (No Direct LLM API Adapter)

While most LLM coding benchmarks invoke raw model HTTP APIs for speed and low cost, real developers apply `Comprehension-Code` policies inside full coding agents whose system prompts, tool loops, and context management heavily influence compliance. We decided to exclude raw LLM API adapters and support only shell-based **Agent Target** CLIs configured via `benchmark/targets.yml`.

- **Considered Options**: Dual adapters (Shell CLI + OpenAI-compatible HTTP API); HTTP API only.
- **Consequences**: Benchmark runs are slower and require local CLI installations, making serial execution, timeouts, and `--resume` mandatory MVP features.

### ADR-0003: Default to Policy-Only Mode in an Out-of-Repo Anti-Leak Sandbox

Because `Comprehension-Code` exports both a Markdown policy and a `.rubocop_personal.yml`, a reader might expect the benchmark to always provide both to the agent inside the repository. We decided to default to **Policy-Only Mode** (withholding `.rubocop.yml` unless `--with-rubocop` is explicitly passed) and to force every **Trial** into an out-of-repo temporary directory. This isolates the true instructional strength of policy wording from linter self-healing and prevents search-capable agents from leaking answers from `benchmark/specs/`.

### ADR-0004: Hybrid Three-Tier Grader (Isolated RuboCop + Ruby Prism AST + Async Human Review)

Roughly two-thirds of the 80 rule options cannot be positively verified by RuboCop alone—either because the cop is asymmetric (`Enabled: false` on the explicit pole) or because the rule is `policy_only`. Rather than introducing native `tree-sitter` C bindings or non-deterministic LLM-as-a-Judge scoring in the MVP, we decided to combine isolated single-cop RuboCop (`DisabledByDefault: true`), Ruby's stdlib `Prism` AST parser (including composite RuboCop + Prism checks against **Vacuous Passes**), and asynchronous `pending_human` review for the 2 pure-semantic rules.

- **Considered Options**: Tree-sitter for all AST checks; LLM-as-a-Judge for semantic and asymmetric rules.
- **Consequences**: Zero extra native dependencies and 100% deterministic grading across 38 of 40 rules in Ruby, while keeping a thin `Grader` interface for future language adapters.

### ADR-0005: Keep `data/rules/ruby_v1.yml` as the Runtime Single Source of Truth for Policies and Cops

Although `probes_ruby_v1.yml` defines the benchmark prompts and contracts, duplicating policy text and RuboCop cop definitions across two files would cause silent drift whenever policy wording is tuned. We decided that the benchmark runner must dynamically load policy text and RuboCop cop settings from `data/rules/ruby_v1.yml` by `rule_id` at runtime, keeping `probes_ruby_v1.yml` strictly responsible for prompts, contracts, and grader checks.
