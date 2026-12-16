# 01: End-to-End Single-Probe Tracer Bullet (Policy-Only + Isolated RuboCop)

**What to build:** Deliver the first complete, end-to-end vertical slice of `comprehension-code benchmark run --target <name> --rule <rule_id>`. Given a declarative targets configuration, a single bidirectional RuboCop **Probe** from `probes_ruby_v1.yml`, and its authoritative policy/cop definitions dynamically loaded from the **Rule Catalog** (`ruby_v1.yml`), the CLI executes both Option A and Option B serially against the configured **Agent Target** inside an out-of-repo **Anti-Leak Sandbox** in **Policy-Only Mode**, verifies behavioral correctness via a static RSpec **Functional Gate**, grades style compliance with an isolated single-cop RuboCop **Compliance Grader**, atomically persists per-**Trial** JSON results and archived artifacts (`solution.rb`, `stdout`/`stderr`), and outputs `summary.json` and `report.md` with **Flip Rate**.

**Blocked by:** None (can start immediately)

**Context References:** `docs/02-Probes-Benchmark/specs.md`, `docs/02-Probes-Benchmark/requirements.md` (`ADR-0001`, `ADR-0002`, `ADR-0003`, `ADR-0005`), `data/rules/ruby_v1.yml`, `data/rules/probes_ruby_v1.yml`

## Acceptance Criteria

- [ ] Running `comprehension-code benchmark run --target <name> --rule <rule_id>` against a stub shell **Agent Target** in `targets.yml` executes both Option A and Option B serially and exits with code `0`.
- [ ] Invalid CLI arguments, unknown target names, unknown `rule_id`s, or missing/malformed `targets.yml` fail fast with a clear error message and a non-zero exit code.
- [ ] Each **Trial** launches the **Agent Target** subprocess with `cwd` set to a fresh, empty **Anti-Leak Sandbox** outside the source repository, containing only `POLICY.md` (dynamically resolved from `ruby_v1.yml` by `rule_id`) and `TASK.md` (zero-leak prompt instructing output to `solution.rb`).
- [ ] The `{{instruction}}` placeholder passed to the target command template is a short, shell-safe, single-line directive (never raw multi-line prompt text), and optional `env` overrides from `targets.yml` are applied to the subprocess.
- [ ] A **Trial** whose **Agent Target** exceeds `--timeout` (default `120s`), exits non-zero, or fails to produce `solution.rb` is recorded as `agent_error` without aborting the remaining **Trial**.
- [ ] A `solution.rb` that fails the static RSpec **Functional Gate** is recorded as `functional_fail` (style is not credited); a `solution.rb` that passes the **Functional Gate** is evaluated by an isolated RuboCop **Compliance Grader** (`AllCops: DisabledByDefault: true`, enabling only the active option's cop(s) via `--config`) and recorded as `pass` or `style_fail`.
- [ ] Every **Trial** atomically persists its structured JSON result along with archived `solution.rb` (if produced) and `stdout`/`stderr` logs inside the **Benchmark Run** output directory.
- [ ] The **Benchmark Run** generates `summary.json` and `report.md` showing per-rule Option A pass rate, Option B pass rate, `Flipped` (`true` iff both A and B pass), and failure reasons.

## Out of Scope

- `Prism` AST grading and composite RuboCop + `Prism` **Vacuous Pass** checks (Ticket 02).
- `--category` filtering, `--trials N` (>1), `--resume`, `--retry-errors`, and `--with-rubocop` mode (Ticket 03).
- `pending_human` status handling and `comprehension-code benchmark review` (Ticket 04).
- Implementing static **Functional Gate** specs for all 40 **Probes** (Ticket 05; include only 1–2 bidirectional RuboCop **Probes** needed to verify this slice).
