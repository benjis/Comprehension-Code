# `comprehension-code` Specification (v1)

## 1. Overview & Purpose

`comprehension-code` is a standalone Ruby CLI tool and the **Implementation-phase** subproject of `comprehension-workflow`.

Its goal is to lower the reading comprehension barrier of AI-generated code without sacrificing functional quality. Through a short binary-choice questionnaire, it captures a developer's personal reading preferences and compiles them into two complementary artifacts:

1. **Pre-stage Guidance (`<language>_implementation_policy.md`)**: Minimal, low-token English instructions injected into AI coding agent context before code generation.
2. **Post-stage Enforcement (`.rubocop_personal.yml`)**: Deterministic RuboCop configuration that enforces matching rules and relaxes conflicting community defaults after code generation.

---

## 2. System Architecture (One-Way Compilation Pipeline)

```text
[Static Rule Catalog] data/rules/ruby_v1.yml          (Read-only source of truth)
        │
        ▼  (CLI onboarding records a / b / no_preference)
[Personal Profile]    ~/.config/comprehension-workflow/policies/<language>_profile.yml
        │
        ▼  (Deterministic exporters)
        ├──▶ <language>_implementation_policy.md      (Pre-stage LLM guidance)
        └──▶ .rubocop_personal.yml                    (Post-stage RuboCop config)
```

The tool **never** mutates user-authored files (such as `AGENTS.md` or a project's `.rubocop.yml`). Integration is strictly opt-in via explicit references (`AGENTS.md` include/reference and `.rubocop.yml` `inherit_from`).

---

## 3. Global Storage & Multi-Language Layout

Default base directory: `~/.config/comprehension-workflow/policies/` (overridable via CLI flags or method parameters for test isolation).

| Artifact | Default Filename | Purpose |
| :--- | :--- | :--- |
| Personal Profile | `<language>_profile.yml` (e.g., `ruby_profile.yml`) | Stores user answers per language |
| Pre-stage Policy | `<language>_implementation_policy.md` (e.g., `ruby_implementation_policy.md`) | Minimal English rules for AI agents |
| Post-stage Linter | `.rubocop_personal.yml` | Personal RuboCop overrides |

---

## 4. Data Contracts

### 4.1 Static Rule Catalog (`data/rules/ruby_v1.yml`)
- **Structure**: Top-level `version` (positive Integer), `language` (non-blank String), `categories` (non-empty Array of `{ id, name }`), and `rules` (non-empty Array).
- **Seed Content (v1)**: 5 orthogonal categories (`branching_and_flow`, `conditions_and_truthiness`, `abstraction_and_methods`, `data_flow_and_collections`, `idioms_and_clarity`) containing 30 binary-choice Ruby rules.
- **Rule Schema**: Each rule has unique `rule_id`, valid `category`, `title`, and `options` with **exact keys** `["a", "b"]`.
- **Option Schema**: Each option has non-blank `label`, `policy`, `code`, and `rubocop: { mode, cops }`.
- **RuboCop Mode Contract**:
  - `builtin`: Active enforcement via native RuboCop cops (`cops` must be a non-empty Hash).
  - `partial`: Relaxes/disables conflicting default cops (`cops` must be a non-empty Hash); positive guidance relies on the Pre-stage Policy.
  - `policy_only`: Semantic preference outside RuboCop's scope (`cops` must be `{}`).
- **Loading & Validation**: Parsed with `YAML.safe_load_file` (disallowing arbitrary classes and aliases). Any missing file, unreadable file, YAML error (`Psych::Exception`), or schema violation fails fast with `ComprehensionCode::RuleCatalog::ValidationError`.

### 4.2 Personal Profile (`<language>_profile.yml`)
- **Format**:
  ```yaml
  version: 1
  language: ruby
  updated_at: "2026-12-13T14:30:00+11:00"
  answers:
    mutually_exclusive_branches: a
    unless_keyword: no_preference
  ```
- **Allowed Choices**: Strictly `"a"`, `"b"`, or `"no_preference"`.
- **Language Validation**: `language` must match `/\A[a-z0-9_]+\z/` to prevent path traversal.
- **Load Behavior**:
  - Missing file: Initializes an empty in-memory profile (`answers: {}`) without creating directories or files.
  - Existing corrupted/invalid file: Fails fast with `ComprehensionCode::ProfileError` (catching `Psych::Exception` and `SystemCallError`); never silently overwrites user data.
  - `updated_at` tolerance: Always written in ISO 8601 format on `save`; optional on `load` (to support manual editing), but if present must be a non-blank String.
  - Orphaned answers: Unknown `rule_id`s removed from newer catalogs are preserved on load and ignored during incremental diff and export.
- **Save Behavior**: Creates missing parent directories (`FileUtils.mkdir_p`) and writes atomically via a same-directory temp file + `File.rename`.
- **Incremental Diff**: `pending_rules(catalog:)` verifies `catalog.language == profile.language` and returns unanswered `Rule` objects in the catalog's original declaration order.

---

## 5. Artifact Compilation Contracts

### 5.1 Pre-stage Policy (`<language>_implementation_policy.md`)
- **Filtering & Grouping**: Iterates through `catalog.categories` and `catalog.rules` in original order. Skips unanswered rules and rules marked `no_preference`. Omits categories with no active rules.
- **Minimal Mode (Default)**: Outputs only the single-sentence English `policy` per active rule to minimize token usage and preserve model attention.
- **Example Mode (`--with-examples`)**: Appends the selected option's `code` as a **Good** example and the unselected option's `code` as a **Bad** example beneath each rule's `policy`.
- **Empty State**: If no rules are active, outputs a valid, clean Markdown file with an auto-generated header comment rather than raising an error.

### 5.2 Post-stage RuboCop Config (`.rubocop_personal.yml`)
- **Filtering**: Skips unanswered rules, `no_preference` rules, and options where `rubocop.mode == "policy_only"`.
- **Merging & Conflict Detection**:
  - Combines `cops` hashes from all active `builtin` and `partial` options.
  - When multiple rules configure the same Cop, performs a deep merge.
  - If two active rules assign conflicting values to the same Cop parameter (e.g., `Enabled: true` vs `Enabled: false`), fails fast with a clear conflict error instead of silently overwriting.
- **Precedence**: Mounted in a project's `.rubocop.yml` via `inherit_from: ~/.config/comprehension-workflow/policies/.rubocop_personal.yml`. Effective precedence: `Community Defaults < Personal Policy < Project-specific .rubocop.yml`.
- **Empty State**: If no cops are emitted, outputs a valid empty YAML file with an auto-generated header comment.

---

## 6. CLI Contract (`comprehension-code`)

Built with `Thor`.

1. **`comprehension-code onboard [--all] [--rule RULE_ID]`**
   - Default mode: Incremental — prompts only for `pending_rules`.
   - `--all`: Prompts for all rules in the catalog.
   - `--rule RULE_ID`: Prompts for a single specific rule (fails cleanly if `RULE_ID` does not exist).
   - Interactive prompt displays rule title and Option A / Option B labels and code snippets. Accepts `a`, `b`, `n` (`no_preference`), or `q` (save and quit).
   - Saves atomically after every single answer so quitting mid-session never loses progress.
   - Upon completion (or single-rule update), automatically runs export and prints integration hints (`AGENTS.md` reference and `.rubocop.yml` `inherit_from` snippet).

2. **`comprehension-code export [--with-examples] [--out-dir DIR]`**
   - Compiles `<language>_implementation_policy.md` and `.rubocop_personal.yml` from the current profile.
   - `--with-examples`: Includes Good/Bad code examples in the Markdown policy.
   - `--out-dir DIR`: Writes exported artifacts to `DIR` instead of the default global policies directory.

3. **`comprehension-code status`**
   - Displays total rules, answered count (`a`/`b`), `no_preference` count, pending count, per-category progress, and active file paths.

---

## 7. Engineering Constraints & Out of Scope

- **Environment**: Ruby `3.4.13`, `rspec`, `rubocop`, `thor`.
- **Coding Style**: Explicit `if/else` for mutually exclusive outcomes, positive predicates (no double negatives), explicit boolean checks, methods $\le 10$ lines, keyword arguments for 2+ parameters, block-level `private` at class bottom, explicit block parameters (`{ |x| x.foo }`).
- **v1 Out of Scope**: Automated LLM evaluation runner, custom AST RuboCop cops, full audit of the community Ruby Style Guide, and non-Ruby rule catalogs (Python/other languages are supported structurally via `<language>_*` naming and deferred to post-v1).