# 02: Prism AST & Composite Compliance Grader (Anti-Vacuous-Pass)

**What to build:** Extend the **Compliance Grader** to support Ruby 3.4's built-in `Prism` AST parser (zero extra native dependencies) and composite grading (isolated RuboCop followed by a `Prism` AST existence check) so that asymmetric rules, `policy_only` syntax rules, and constructs vulnerable to **Vacuous Passes** are graded deterministically. Verify the new grading modes end-to-end through `comprehension-code benchmark run` using representative **Probes** (at least one pure-`Prism` **Probe** and one composite RuboCop + `Prism` **Probe**).

**Blocked by:** `01: End-to-End Single-Probe Tracer Bullet (Policy-Only + Isolated RuboCop)`

**Context References:** `docs/02-Probes-Benchmark/specs.md`, `docs/02-Probes-Benchmark/requirements.md` (`ADR-0004`), `data/rules/probes_ruby_v1.yml`, Ticket `01`

## Acceptance Criteria

- [ ] A **Probe** option routed to `prism` is graded deterministically using Ruby's standard-library `Prism` parser (no external native AST gems) after passing the **Functional Gate**.
- [ ] A **Probe** option requiring composite grading runs isolated RuboCop first and then its `Prism` AST existence check; both must succeed for the **Trial** to be recorded as `pass`.
- [ ] **Vacuous Pass** rejection: a `solution.rb` that passes the **Functional Gate** and triggers zero RuboCop offenses by avoiding the targeted construct (e.g., skipping ternary `?:` or `&:sym`) is rejected as `style_fail` with a clear failure reason.
- [ ] Both pure-`Prism` and composite **Compliance Grader** checks are verified against known-good Option A snippets, known-good Option B snippets, and known-bad/vacuous snippets.
- [ ] The grading abstraction remains cleanly decoupled from Ruby-specific details at its external boundary so future language graders can plug in without altering the runner or report schema.

## Out of Scope

- `--category` filtering, `--trials N`, `--resume`, `--retry-errors`, and `--with-rubocop` mode (Ticket 03).
- `pending_human` status handling and `comprehension-code benchmark review` (Ticket 04).
- Implementing all 40 Ruby **Probes** and their AST checks (Ticket 05; include only the 2–3 representative **Probes** needed to prove pure-`Prism` and composite grading).
