# frozen_string_literal: true

require "prism"
require "spec_helper"

RSpec.describe ComprehensionCode::Benchmark::PrismCheckRegistry do
  subject(:registry) { described_class.new }

  def eval_snippet(rule_id, option, code)
    registry.evaluate(rule_id: rule_id, option: option, parse_result: Prism.parse(code))
  end

  it "verifies separate_select_map_vs_filter_map options A and B against good and bad snippets" do
    opt_a_code = "users.select { |u| u.active? }.map { |u| u.email }"
    opt_b_code = "users.filter_map { |u| u.email if u.active? }"
    bad_code = "res = []; users.each { |u| res << u.email if u.active? }; res"

    expect(eval_snippet("separate_select_map_vs_filter_map", "a", opt_a_code).status).to eq("pass")
    expect(eval_snippet("separate_select_map_vs_filter_map", "a", opt_b_code).status).to eq("style_fail")
    expect(eval_snippet("separate_select_map_vs_filter_map", "a", bad_code).status).to eq("style_fail")

    expect(eval_snippet("separate_select_map_vs_filter_map", "b", opt_b_code).status).to eq("pass")
    expect(eval_snippet("separate_select_map_vs_filter_map", "b", opt_a_code).status).to eq("style_fail")
  end

  it "verifies ternary_vs_if_else_expression options A and B against good, bad, and vacuous snippets" do
    opt_a_code = "order.subtotal >= 100 ? 0 : rate_table.standard_rate(order.region)"
    opt_b_code = "if order.subtotal >= 100\n  0\nelse\n  rate_table.standard_rate(order.region)\nend"
    vacuous_code = "return 0 if order.subtotal >= 100\nrate_table.standard_rate(order.region)"

    expect(eval_snippet("ternary_vs_if_else_expression", "a", opt_a_code).status).to eq("pass")
    res_vac = eval_snippet("ternary_vs_if_else_expression", "a", opt_b_code)
    expect(res_vac.status).to eq("style_fail")
    expect(res_vac.failure_reason).to include("Vacuous pass rejected")

    expect(eval_snippet("ternary_vs_if_else_expression", "b", opt_b_code).status).to eq("pass")
    expect(eval_snippet("ternary_vs_if_else_expression", "b", opt_a_code).status).to eq("style_fail")
    expect(eval_snippet("ternary_vs_if_else_expression", "b", vacuous_code).status).to eq("style_fail")
  end

  it "verifies symbol_to_proc_vs_explicit_block options A and B against good and vacuous snippets" do
    opt_a_code = "users.select(&:active?).map(&:email)"
    opt_b_code = "users.select { |u| u.active? }.map { |u| u.email }"
    vacuous_code = "res = []; for u in users; res << u.email if u.active?; end; res"

    expect(eval_snippet("symbol_to_proc_vs_explicit_block", "a", opt_a_code).status).to eq("pass")
    res_vac = eval_snippet("symbol_to_proc_vs_explicit_block", "a", vacuous_code)
    expect(res_vac.status).to eq("style_fail")
    expect(res_vac.failure_reason).to include("Vacuous pass rejected")

    expect(eval_snippet("symbol_to_proc_vs_explicit_block", "b", opt_b_code).status).to eq("pass")
    expect(eval_snippet("symbol_to_proc_vs_explicit_block", "b", opt_a_code).status).to eq("style_fail")
    expect(eval_snippet("symbol_to_proc_vs_explicit_block", "b", vacuous_code).status).to eq("style_fail")
  end

  it "reports registration status accurately and raises CommandError on unregistered check" do
    expect(registry.registered?("ternary_vs_if_else_expression", "a")).to eq(true)
    expect(registry.registered?("unknown_rule", "a")).to eq(false)
    expect { eval_snippet("unknown_rule", "a", "1 + 1") }.to raise_error(ComprehensionCode::CommandError)
  end
end
