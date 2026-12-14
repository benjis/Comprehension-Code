# Ticket 06: Bilingual Onboarding (`en` / `zh`) & Terminal Prompter UX

- **Status**: Ready
- **Blocked by**: `05: Comprehension-Code CLI (onboard / export / status)`
- **Reference**: `docs/spec.md`, `docs/requirement-discovery.md`, `docs/tickets/05-cli.md`

## Goal & Scope

Upgrade the interactive `onboard` experience with lightweight bilingual localization (`en` and `zh`) and polished terminal rendering (consistent multi-line code indentation and TTY-aware color highlighting), while keeping all persisted profiles, compiled policies, and RuboCop configurations strictly English and backward-compatible.

**Out of Scope**:
- Introducing heavy i18n frameworks (e.g., `i18n` gem).
- Localizing `ruby_implementation_policy.md`, `.rubocop_personal.yml`, `ruby_profile.yml`, or the `status` / `export` CLI output.
- Adding new programming languages beyond Ruby.

## External Contract

- **CLI Option**:
  ```text
  comprehension-code onboard [--lang en|zh] [--all] [--rule RULE_ID] [--policies-dir DIR] [--catalog PATH]
  ```
  - `--lang` defaults to `"en"`.
  - Unsupported values (e.g., `--lang fr`) fail fast with a readable error on `$stderr` and exit code `1` (no raw stack trace).
- **Artifact Invariance**:
  - `data/rules/ruby_v1.yml` remains strictly English and preserves its existing Ticket 01 schema (`category.id`, `category.name`, `rule_id`, `title`, `label`, `policy`, `code`, `rubocop`).
  - Auto-export triggered after `onboard --lang zh` must still produce pure-English `ruby_implementation_policy.md` and `.rubocop_personal.yml`.

## Behavioral Requirements & Acceptance Criteria

1. **Pure-English Base Catalog (`ruby_v1.yml`)**:
   - All `category.name`, `rule.title`, and `option.label` entries in `data/rules/ruby_v1.yml` are written in clear, natural English.
   - No `category.id`, `rule_id`, `policy`, or `rubocop` entries are altered; existing `ruby_profile.yml` files and all prior specs remain valid.
2. **Bilingual Onboarding Localization (`--lang en|zh`)**:
   - Running `onboard` (or `onboard --lang en`) displays English category names, rule titles, option labels, and interactive prompts/feedback messages.
   - Running `onboard --lang zh` displays Chinese category names, rule titles, option labels, and interactive prompts/feedback messages.
   - Missing or invalid `--lang` values other than `en` / `zh` raise `CommandError` and exit with status `1`.
   - Localization data is kept lightweight (plain YAML/Ruby, no external i18n gem).
3. **Prompter Multi-Line Code Indentation**:
   - `OnboardPrompter` displays the category name alongside the rule header (e.g., `[1/30] [<category>] <title> (<rule_id>)`).
   - Every non-empty line of Option A and Option B `code` is uniformly indented (e.g., 4 spaces), preserving relative indentation inside the snippet, leaving blank lines empty (no trailing whitespace), and avoiding extra trailing blank lines.
4. **TTY-Aware Option Color Highlighting**:
   - When `output.respond_to?(:tty?) && output.tty?` is true, Option A is highlighted in ANSI red (`\e[31m...\e[0m`) and Option B is highlighted in ANSI green (`\e[32m...\e[0m`).
   - When output is not a TTY (e.g., piped output or `StringIO` in tests), plain text without ANSI escape sequences is rendered.
5. **Verification & Code Quality**:
   - Acceptance tests cover `onboard --lang en`, `onboard --lang zh` (verifying localized prompt output AND pure-English auto-exported artifacts), and invalid `--lang` failure.
   - Unit tests cover TTY (ANSI colored) vs. non-TTY (plain text) rendering, multi-line code indentation alignment, and locale lookup/validation.
   - All new code, comments, tests, and CW artifacts are written in English; `bundle exec rspec` and `bundle exec rubocop` pass cleanly.