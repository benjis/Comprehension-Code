# Walkthrough: `OnboardCommand#call`

- **Target**: `ComprehensionCode::OnboardCommand#call` ([onboard_command.rb](file:///Users/benjis/Sources/Comprehension-Code/lib/comprehension_code/onboard_command.rb#L15-L23))
- **Source Commit / Ref**: `d87815b4e02d373bde033cc0cea4f186c9ff05ef` (`feat/implementation/bilingual-onboarding-and-prompter-ux`)
- **Generated At**: `2026-12-14T14:43:00+11:00`

## 1. Global Mental Model

`OnboardCommand#call` orchestrates an interactive preference-collection session over a `RuleCatalog` and `ProfileStore`. It validates mutually exclusive CLI flags first, selects which rules to ask (`--all`, `--rule`, or unanswered pending rules), prompts the user one rule at a time with atomic saves after every answer, and triggers pure-English artifact export only if the session finishes without quitting.

```mermaid
flowchart TD
  step_call["OnboardCommand#call"] --> step_validate["validate_mode!"]
  step_validate --> step_select["select_target_rules"]
  step_select -->|"rules.any? == false"| step_all_answered["@prompter.info(ui(:all_answered))"]
  step_select -->|"rules.any? == true"| step_session["complete_session?(rules)"]
  step_session --> step_prompt_rule["prompt_rule (category + locale lookup)"]
  step_prompt_rule -->|"choice == :quit"| step_quit["@prompter.info(ui(:progress_saved)) -> false"]
  step_session -->|"choice == a / b / no_preference"| step_save["save_choice (record + atomic save)"]
  step_save -->|"all rules answered"| step_export["ExportCommand#call (English @catalog)"]
```

## 2. Data Transformation Trace

### Happy Path (Real test fixture: `onboard --lang zh --rule mutually_exclusive_branches` with input `"a\n"`)

| Step | Method | Input Shape | Output & State Change |
| --- | --- | --- | --- |
| 1 | `OnboardCommand#call` | `@all = false`, `@rule_id = "mutually_exclusive_branches"`, `@prompter.locale.lang = "zh"` | Enters `validate_mode!` |
| 2 | `validate_mode!` | `@all = false`, `@rule_id = "mutually_exclusive_branches"` | Calls `validate_rule_id!`, finds `Rule(rule_id: "mutually_exclusive_branches")`, returns `nil` |
| 3 | `select_target_rules` | `@rule_id` present | Returns `[Rule("mutually_exclusive_branches")]` |
| 4 | `prompt_rule` | `rule`, `index: 1`, `total: 1` | Looks up `Category(id: "branching_and_flow")`, resolves `"分支与控制流"` via `@prompter.locale.category_name`, calls `@prompter.prompt` -> returns `"a"` |
| 5 | `save_choice` | `rule_id: "mutually_exclusive_branches"`, `choice: "a"` | Updates `@profile` in memory and atomically writes `ruby_profile.yml` |
| 6 | `export_artifacts` | `complete_session?` returned `true` | Runs `ExportCommand.new(catalog: @catalog, profile: @profile, output: @prompter.output).call`, writing pure-English `ruby_implementation_policy.md` and `.rubocop_personal.yml` |

### Error / Boundary Path (Illustrative: `onboard --all --rule r1` or quitting mid-session with `"q\n"`)

| Case | Method | Input Shape | Output & State Change |
| --- | --- | --- | --- |
| Conflicting flags | `validate_mode!` | `@all = true`, `@rule_id = "r1"` | Raises `CommandError("Cannot combine --all and --rule options.")`; caught by `CLI.run` (exit code `1`) |
| Quit mid-session | `complete_session?` | Rule 1 gets `"b"`, Rule 2 gets `"q"` (`:quit`) | Rule 1 is already persisted in `ruby_profile.yml`; prints localized `ui(:progress_saved)`, returns `false`, and skips `export_artifacts` |

## 3. Annotated Code Walkthrough

### Entry Point & Mode Selection ([onboard_command.rb](file:///Users/benjis/Sources/Comprehension-Code/lib/comprehension_code/onboard_command.rb#L15-L48))

```ruby
def call
  validate_mode!
  rules = select_target_rules
  if rules.any?
    export_artifacts if complete_session?(rules)
  else
    @prompter.info(@prompter.locale.ui(:all_answered))
  end
end
```

- **Validation before selection**: `validate_mode!` rejects `--all` combined with `--rule` and rejects unknown `--rule` IDs before any prompt or file write occurs.
- **Explicit `if/else` outcome**: When `rules` is empty (all rules already answered in default incremental mode), it prints the localized `:all_answered` hint instead of triggering an export.

### Session Loop, Category Lookup & Atomic Save ([onboard_command.rb](file:///Users/benjis/Sources/Comprehension-Code/lib/comprehension_code/onboard_command.rb#L50-L75))

```ruby
def complete_session?(rules)
  rules.each_with_index do |rule, index|
    choice = prompt_rule(rule: rule, index: index + 1, total: rules.length)
    if choice == :quit
      @prompter.info(@prompter.locale.ui(:progress_saved))
      return false
    end
    save_choice(rule_id: rule.rule_id, choice: choice)
  end
  true
end

def prompt_rule(rule:, index:, total:)
  category = @catalog.find_category(rule.category)
  category_name = category.nil? ? nil : @prompter.locale.category_name(category)
  @prompter.prompt(rule: rule, index: index, total: total, category_name: category_name)
end
```

- **Per-answer persistence**: `save_choice` calls `@profile.record` and `@profile.save` inside the loop after each answer, so quitting with `q` or EOF on rule `k` never loses answers `1..k-1`.
- **Locale isolation**: `prompt_rule` reads `@prompter.locale` for display-only `category_name` translation, while `export_artifacts` passes the base English `@catalog` to `ExportCommand`.

## 4. Comprehension Gotchas

- **Data shape barrier (`category` may be `nil`)**: In synthetic unit-test catalogs where `Rule#category` does not match any `Category` in `@catalog.categories`, `RuleCatalog#find_category` returns `nil`. `prompt_rule` guards against this by passing `category_name: nil`, which `OnboardPrompter` handles by omitting `[<category_name>]` from the header.
- **Business contract barrier (`complete_session?` boolean return)**: Returning `false` on `:quit` is the sole gate preventing `export_artifacts` from running on an incomplete session; `export_artifacts` is only invoked when every targeted rule in the session is answered.
- **Design barrier (locale ownership)**: `OnboardCommand` takes `prompter:` (5 keyword arguments total) and reads `@prompter.locale` rather than accepting a separate `locale:` parameter, keeping `OnboardCommand#initialize` within the 5-parameter RuboCop limit while guaranteeing the command and prompter share the same active locale.
