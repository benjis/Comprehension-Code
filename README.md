# Comprehension-Code

**English** · [简体中文](README.zh-CN.md)

> **Not another style guide.**  
> AI-generated code should adapt to how *you* read and reason—not force you to decode generic community idioms.

**`comprehension-code`** is a personal code comprehension compiler for AI-assisted development, and the **Implementation-phase** companion to [Comprehension-Workflow](https://github.com/benjis/Comprehension-Workflow).

AI coding agents are great at producing working code, yet their default output often mirrors rigid community style guides—guard clauses that split mutually exclusive branches, inverted `unless` conditions, or terse idioms that slow down your review. Rather than asking you to live with that friction, `comprehension-code` captures how you read fastest through a short binary-choice questionnaire and compiles your preferences into two layers of protection:

1. **Pre-stage Guidance (`ruby_implementation_policy.md`)** — Concise, low-token instructions fed to your AI agent *before* it writes a single line, steering its output toward your mental model.
2. **Post-stage Verification (`.rubocop_personal.yml`)** — A deterministic RuboCop configuration that verifies correctness and enforces your choices *after* generation: actively enforcing matching rules (`builtin`) and relaxing conflicting community defaults (`partial`).

*Currently supports **Ruby** (with RuboCop). Under the hood, policy compilation is decoupled from linter compilation to leave room for additional languages later.*

---

## How It Works

```text
[Static Rule Catalog]  data/rules/ruby_v1.yml          (5 categories, 40 binary choices)
         │
         ▼  comprehension-code onboard (records a / b / no_preference)
[Personal Profile]     ~/.config/comprehension-workflow/policies/ruby_profile.yml
         │
         ▼  comprehension-code export (deterministic compilation)
         ├──▶ ruby_implementation_policy.md            (Pre-stage AI guidance)
         └──▶ .rubocop_personal.yml                    (Post-stage RuboCop config)
```

> **Non-invasive by design:** `comprehension-code` never edits your hand-written `AGENTS.md` or project `.rubocop.yml`. You opt in explicitly via references.

---

## Setup

- **Ruby**: `3.4.13`
- **Bundler**

```bash
git clone <your-repo-url>
cd comprehension-code
bundle install
```

---

## Usage

### 1. Build Your Profile (`onboard`)

Walk through side-by-side Option A vs. Option B code snippets in your terminal. Every answer is saved atomically, so you can quit anytime with `q` and pick up right where you left off.

```bash
# Default incremental mode (English): only prompts unanswered rules
bundle exec bin/comprehension-code onboard

# Run interactive onboarding in Chinese (en | zh, defaults to en)
bundle exec bin/comprehension-code onboard --lang zh

# Re-answer all 40 rules
bundle exec bin/comprehension-code onboard --all

# Revisit a single rule
bundle exec bin/comprehension-code onboard --rule mutually_exclusive_branches
```

Prompt controls:
- `a` — Prefer Option A
- `b` — Prefer Option B
- `n` — No preference (`no_preference`; omitted from generated artifacts)
- `q` — Save progress and quit

Once you finish the target rules, `onboard` automatically compiles and exports both artifacts.

> **Bilingual onboarding, English artifacts**: `--lang zh` localizes the interactive prompts, category headers, and option labels via `data/locales/ruby_v1_zh.yml`. Your saved profile (`ruby_profile.yml`) and exported policy/RuboCop artifacts always remain pure English.

![Interactive onboarding terminal prompt](docs/images/onboard-screenshot.png)

### 2. Re-compile Artifacts (`export`)

Regenerate `ruby_implementation_policy.md` and `.rubocop_personal.yml` from your saved profile whenever you need them.

```bash
# Minimal mode (default): one crisp sentence per rule to keep prompt tokens low
bundle exec bin/comprehension-code export

# Example mode: include Good / Bad code snippets under each rule
bundle exec bin/comprehension-code export --with-examples

# Write artifacts to a custom directory
bundle exec bin/comprehension-code export --out-dir ./tmp/policies
```

### 3. Check Progress (`status`)

Inspect your overall completion, per-category counts, and active file paths.

```bash
bundle exec bin/comprehension-code status
```

### Global Options

All subcommands accept:
- `--policies-dir DIR` — Override the default `~/.config/comprehension-workflow/policies` directory.
- `--catalog PATH` — Override the default `data/rules/ruby_v1.yml` catalog path.

---

## Integrating into Your Projects

### Pre-stage: AI Coding Agents (`AGENTS.md` / System Prompt)

Point your agent to the generated policy file in `AGENTS.md` (or your Comprehension-Workflow setup):

```markdown
## Implementation Policy
Follow the personal coding comprehension policy defined in:
`~/.config/comprehension-workflow/policies/ruby_implementation_policy.md`
```

### Post-stage: RuboCop (`.rubocop.yml`)

Inherit your personal RuboCop config in your project's `.rubocop.yml`:

```yaml
inherit_from:
  - ~/.config/comprehension-workflow/policies/.rubocop_personal.yml
```

Effective precedence: `Community Defaults < Personal Policy < Project-specific .rubocop.yml`.

---

## Probes Benchmark & Cross-Model Compatibility

Every rule in `data/rules/ruby_v1.yml` is empirically tested with an isolated **Probes Benchmark** (`40 rules × Option A/B = 80 policy-only trials`). Each trial runs an agent in a clean temp workspace with only `POLICY.md` and a neutral prompt, then grades both **functional correctness** (RSpec contract) and **policy compliance** (isolated RuboCop, Prism AST anti-vacuous-pass checks, or human review).

### Verified Baselines (Policy-Only Flip Rate)

| Target | Agent Harness | Model | Mode | Flipped Rules | Report |
| --- | --- | --- | --- | --- | --- |
| `agy_hydrogen_medium` | Antigravity CLI (`agy`) | Gemini 4 Hydrogen (Medium) | `policy_only` | **40/40 (100.0%)** | [report.md](benchmark/runs/baseline_agy_hydrogen_medium/report.md) |
| `agy_sonnet_5_5_low` | Antigravity CLI (`agy`) | Claude Sonnet 5.5 (Low) | `policy_only` | **40/40 (100.0%)** | [report.md](benchmark/runs/baseline_agy_sonnet_5_5_low/report.md) |
| `dsh_deepseek_4_1` | DeepSeek Harness (`dsh` headless) | DeepSeek 4.1 (`deepseek-flash`, low) | `policy_only` | **40/40 (100.0%)** | [report.md](benchmark/runs/baseline_dsh_deepseek_4_1/report.md) |

### Running & Contributing Benchmark Results

1. Copy `benchmark/targets.example.yml` to `benchmark/targets.yml` (gitignored) and configure your local harness CLI paths.
2. Run a single-rule smoke test or the full 40-rule suite:
   ```bash
   # Single rule smoke test
   bundle exec bin/comprehension-code benchmark run --target agy_hydrogen_medium --rule stabby_lambda_vs_lambda_keyword

   # Full 40-rule suite
   bundle exec bin/comprehension-code benchmark run --target agy_hydrogen_medium --timeout 180
   ```
3. **Proposing a policy change or adding a new harness**: Published baselines under `benchmark/runs/baseline_*` retain their `trials/*.json` so you can delete only the affected `<rule_id>__*.json` files and run `--resume baseline_<target>` to verify cross-harness compatibility incrementally. See `AGENTS.md` for the full regression workflow.

---

## Companion Project

`comprehension-code` is designed to work standalone or alongside **[Comprehension-Workflow](https://github.com/benjis/Comprehension-Workflow)**, which governs the full design-review-implement loop so AI-generated code stays understandable from architecture down to individual lines.

---

## Development & Verification

Run the benchmark and unit test suite:

```bash
bundle exec rspec spec/acceptance/benchmark_*.rb spec/unit/benchmark/
```

Architecture decisions, domain glossary, and specs live in:
- `docs/spec.md`
- `docs/requirement-discovery.md`
- `docs/tickets/`