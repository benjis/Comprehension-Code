# 04: Asynchronous Human Verification (benchmark review)

**What to build:** Enable unattended batch execution for pure-semantic **Probes** (`grader: human`) by recording passing **Functional Gate** outputs as `pending_human` and excluding them from Pass Rate and **Flip Rate** denominators until reviewed. Deliver the interactive `comprehension-code benchmark review <run_id>` command so a human reviewer can inspect each `pending_human` **Trial**'s archived `solution.rb` alongside its `check` criteria, record `pass` or `style_fail` (or skip/quit), and automatically regenerate `summary.json` and `report.md`.

**Blocked by:** `01: End-to-End Single-Probe Tracer Bullet (Policy-Only + Isolated RuboCop)`

**Context References:** `docs/02-Probes-Benchmark/specs.md`, `docs/02-Probes-Benchmark/requirements.md` (`ADR-0004`), Ticket `01`

## Acceptance Criteria

- [ ] During `comprehension-code benchmark run`, any **Trial** whose option uses `grader: human` and passes the **Functional Gate** is recorded as `pending_human` (with `solution.rb` archived) without blocking or prompting for user input.
- [ ] If a `grader: human` **Trial** fails the **Functional Gate**, it is recorded directly as `functional_fail` (never `pending_human`).
- [ ] In `summary.json` and `report.md`, unreviewed `pending_human` **Trials** are reported separately and excluded from Overall Pass Rate and **Flip Rate** denominators.
- [ ] Running `comprehension-code benchmark review <run_id>` displays each `pending_human` **Trial**'s `rule_id`, option, `check` criteria, and archived `solution.rb`, and accepts `p` (pass), `f` (style_fail), `s` (skip), or `q` (quit).
- [ ] Recording decisions in `benchmark review` updates the persisted **Trial** JSONs and regenerates `summary.json` and `report.md` so resolved **Trials** are included in Overall Pass Rate and **Flip Rate**; quitting mid-review preserves already-recorded decisions and exits `0`.
- [ ] Invoking `benchmark review` with an unknown `<run_id>` exits non-zero with a clear error message.

## Out of Scope

- LLM-as-a-Judge automated grading for semantic rules.
- Populating all 40 Ruby **Probes** (Ticket 05; verify with at least 1 `grader: human` **Probe**).
