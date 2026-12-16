# 03: Run Resilience, Filtering, Multi-Trial & --with-rubocop Comparison

**What to build:** Add full batch-run control and controlled linter-comparison capabilities to `comprehension-code benchmark run`: filtering by `--category`, repeating each option `--trials N` times with strict `100%` dual-pole **Flip Rate** calculation, resuming interrupted **Benchmark Runs** with `--resume <run_id>` (locking original experimental variables) and `--retry-errors`, and toggling `--with-rubocop` to inject an isolated single-rule `.rubocop.yml` into the **Anti-Leak Sandbox**.

**Blocked by:** `01: End-to-End Single-Probe Tracer Bullet (Policy-Only + Isolated RuboCop)`

**Context References:** `docs/02-Probes-Benchmark/specs.md`, `docs/02-Probes-Benchmark/requirements.md` (`ADR-0001`, `ADR-0003`), Ticket `01`

## Acceptance Criteria

- [ ] `--category <id>` runs only **Probes** belonging to the specified category; an unknown category ID exits non-zero with a clear error message.
- [ ] `--trials <N>` executes `N` serial **Trials** per option (A and B); `summary.json` and `report.md` report per-option pass rates, and a rule is marked `Flipped = true` if and only if both Option A and Option B achieve a `100%` pass rate across all `N` **Trials**.
- [ ] `--resume <run_id>` skips all already-completed **Trials** from the existing **Benchmark Run** and executes only the remaining **Trials**; passing a mismatched `--target` or `--with-rubocop` mode compared to the original run fails fast with a non-zero exit code.
- [ ] `--resume <run_id> --retry-errors` re-runs **Trials** previously recorded as `agent_error` while still skipping all other terminal statuses, updating persisted results and regenerating `summary.json` and `report.md`.
- [ ] When `--with-rubocop` is passed, each **Trial**'s **Anti-Leak Sandbox** additionally contains a `.rubocop.yml` with `AllCops: DisabledByDefault: true` and only the active rule option's cop(s) enabled, and `TASK.md` informs the **Agent Target** that it may run `rubocop`.
- [ ] When `--with-rubocop` is not passed (**Policy-Only Mode**), no `.rubocop.yml` exists in the **Anti-Leak Sandbox**.

## Out of Scope

- Parallel **Trial** execution (MVP is strictly serial).
- `pending_human` status handling and `comprehension-code benchmark review` (Ticket 04).
- Populating all 40 Ruby **Probes** (Ticket 05).
