# Benchmark Report: baseline_agy_hydrogen_medium

- **Target**: `agy_hydrogen_medium`
- **Mode**: `policy_only`
- **Evaluated Rules**: 40 (Pending Human: 0)
- **Flipped Rules**: 40/40 (100.0%)

| Rule ID | Option A | Option B | Flipped | Failure Reasons |
| --- | --- | --- | --- | --- |
| `guard_clauses_vs_nested_conditionals` | 100.0% | 100.0% | true |  |
| `modifier_conditionals_vs_block_conditionals` | 100.0% | 100.0% | true |  |
| `unless_keyword` | 100.0% | 100.0% | true |  |
| `no_double_negative` | 100.0% | 100.0% | true |  |
| `negated_if_else_order` | 100.0% | 100.0% | true |  |
| `compound_condition_extraction` | 100.0% | 100.0% | true |  |
| `implicit_vs_explicit_return` | 100.0% | 100.0% | true |  |
| `ternary_vs_if_else_expression` | 100.0% | 100.0% | true |  |
| `conditional_assignment_vs_branch_assignment` | 100.0% | 100.0% | true |  |
| `case_dispatch_vs_if_elsif_comparisons` | 100.0% | 100.0% | true |  |
| `symbolic_vs_english_boolean_operators` | 100.0% | 100.0% | true |  |
| `symbol_to_proc_vs_explicit_block` | 100.0% | 100.0% | true |  |
| `anonymous_block_params_vs_named_params` | 100.0% | 100.0% | true |  |
| `endless_methods_vs_standard_def_end` | 100.0% | 100.0% | true |  |
| `stabby_lambda_vs_lambda_keyword` | 100.0% | 100.0% | true |  |
| `block_delimiters_style` | 100.0% | 100.0% | true |  |
| `tap_and_then_pipelines_vs_intermediate_vars` | 100.0% | 100.0% | true |  |
| `functional_folding_vs_imperative_accumulation` | 100.0% | 100.0% | true |  |
| `separate_select_map_vs_filter_map` | 100.0% | 100.0% | true |  |
| `pattern_matching_vs_imperative_destructuring` | 100.0% | 100.0% | true |  |
| `hash_value_omission_vs_explicit_key_values` | 100.0% | 100.0% | true |  |
| `struct_and_data_vs_explicit_classes` | 100.0% | 100.0% | true |  |
| `class_self_block_vs_def_self_methods` | 100.0% | 100.0% | true |  |
| `extend_self_vs_module_function` | 100.0% | 100.0% | true |  |
| `nested_namespaces_vs_compact_colon_children` | 100.0% | 100.0% | true |  |
| `keyword_arguments_vs_positional_defaults` | 100.0% | 100.0% | true |  |
| `immutable_transformations_vs_in_place_mutation` | 100.0% | 100.0% | true |  |
| `double_negation_vs_explicit_boolean_check` | 100.0% | 100.0% | true |  |
| `safe_navigation_chains_vs_explicit_nil_checks` | 100.0% | 100.0% | true |  |
| `hash_fetch_vs_bracket_access` | 100.0% | 100.0% | true |  |
| `fail_fast_contracts_vs_defensive_guards` | 100.0% | 100.0% | true |  |
| `implicit_method_rescue_vs_explicit_begin_end` | 100.0% | 100.0% | true |  |
| `inline_rescue_modifier_vs_explicit_rescue_block` | 100.0% | 100.0% | true |  |
| `raise_only_vs_semantic_fail_and_raise` | 100.0% | 100.0% | true |  |
| `single_level_abstraction_vs_linear_methods` | 100.0% | 100.0% | true |  |
| `inline_vs_grouped_access_modifiers` | 100.0% | 100.0% | true |  |
| `explicit_self_vs_implicit_receiver` | 100.0% | 100.0% | true |  |
| `alias_method_vs_alias_keyword` | 100.0% | 100.0% | true |  |
| `explicit_methods_vs_dynamic_metaprogramming` | 100.0% | 100.0% | true |  |
| `named_match_data_and_english_globals_vs_perl_magic_vars` | 100.0% | 100.0% | true |  |
