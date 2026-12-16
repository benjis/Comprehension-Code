# 05: Full 40-Probe Ruby Catalog Gates, Graders & Contract Verification

**What to build:** Complete the full 40-**Probe** (80-option) Ruby benchmark dataset by implementing all remaining static RSpec **Functional Gate** specs and all remaining `Prism` / composite **Compliance Grader** checks defined in `probes_ruby_v1.yml`. Provide an automated contract verification suite proving that every **Functional Gate** and every **Compliance Grader** accurately accepts known-good Option A and Option B implementations and rejects known-bad or **Vacuous Pass** implementations, and verify a full 40-**Probe** end-to-end **Benchmark Run** (including `benchmark review`) against a stub **Agent Target**.

**Blocked by:** `02: Prism AST & Composite Compliance Grader (Anti-Vacuous-Pass)`, `03: Run Resilience, Filtering, Multi-Trial & --with-rubocop Comparison`, `04: Asynchronous Human Verification (benchmark review)`

**Context References:** `docs/02-Probes-Benchmark/specs.md`, `docs/02-Probes-Benchmark/requirements.md` (`ADR-0001`, `ADR-0004`, `ADR-0005`), `ruby_v1.yml`, `data/rules/probes_ruby_v1.yml`, Tickets `02`, `03`, `04`

## Acceptance Criteria

- [ ] All 40 `rule_id`s in `ruby_v1.yml` have a corresponding **Probe** in `probes_ruby_v1.yml`, a static RSpec **Functional Gate** matching its `contract`, and a wired **Compliance Grader** (RuboCop, `Prism`, composite RuboCop + `Prism`, or `human`) for both Option A and Option B.
- [ ] Automated contract tests verify all 40 **Functional Gates** and all 76 automated **Compliance Grader** options (37 RuboCop / composite + 39 `Prism`) against known-good Option A snippets, known-good Option B snippets, and known-bad / **Vacuous Pass** snippets with zero false positives and zero false negatives.
- [ ] All 4 `human` options (across `fail_fast_contracts_vs_defensive_guards` and `single_level_abstraction_vs_linear_methods`) pass their **Functional Gates** with known-good snippets and transition cleanly to `pending_human`.
- [ ] A full 40-**Probe** (80-**Trial**) end-to-end `comprehension-code benchmark run` against a stub **Agent Target** completes with exit code `0`, followed by `comprehension-code benchmark review <run_id>` resolving all 4 `pending_human` **Trials**, producing a complete `summary.json` and `report.md` covering all 40 rules.
- [ ] All existing `Comprehension-Code` RSpec tests and RuboCop checks remain green on Ruby >= 3.4.

## Out of Scope

- Integrated multi-rule macro-tasks.
- Non-Ruby language **Probes** or graders.
- Running live paid/external LLM benchmarks as part of the automated test suite.
