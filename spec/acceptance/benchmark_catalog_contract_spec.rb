# frozen_string_literal: true

require "spec_helper"
require "tmpdir"
require "yaml"

RSpec.describe "Full 40-Probe Ruby Catalog Contract Verification" do
  let(:rule_catalog) { ComprehensionCode::RuleCatalog.load(File.expand_path("../../data/rules/ruby_v1.yml", __dir__)) }
  let(:probe_catalog) do
    ComprehensionCode::Benchmark::ProbeCatalog.load(File.expand_path("../../data/rules/probes_ruby_v1.yml", __dir__))
  end
  let(:gate) { ComprehensionCode::Benchmark::FunctionalGate.new }
  let(:grader) { ComprehensionCode::Benchmark::ComplianceGrader.new }
  let(:fixtures) { YAML.safe_load_file(File.expand_path("../fixtures/probe_solutions_ruby_v1.yml", __dir__)) }

  def grade_snippet(tmp, rule, probe, opt_key, code)
    path = File.join(tmp, "#{rule.rule_id}_#{opt_key}.rb")
    File.write(path, code)
    grader.call(
      solution_path: path, rule_id: rule.rule_id, option: opt_key,
      probe_option: probe.option(opt_key), rule_option: rule.options.fetch(opt_key)
    )
  end

  it "aligns all 40 rules in ruby_v1.yml with probes_ruby_v1.yml, static specs, and ComplianceGrader" do
    expect(rule_catalog.rules.size).to eq(40)
    expect(probe_catalog.all.size).to eq(40)

    rule_catalog.rules.each do |rule|
      probe = probe_catalog.find!(rule.rule_id)
      expect { gate.spec_path!(rule.rule_id) }.not_to raise_error
      expect { grader.validate_supported!(probe) }.not_to raise_error
      expect(fixtures).to have_key(rule.rule_id), "Missing fixture for #{rule.rule_id}"
    end
  end

  it "verifies all 40 Functional Gates and all 80 Compliance Grader options with zero false positives or negatives" do
    Dir.mktmpdir do |tmp|
      rule_catalog.rules.each do |rule|
        probe = probe_catalog.find!(rule.rule_id)
        fx = fixtures.fetch(rule.rule_id)

        %w[a b].each do |opt_key|
          other_key = opt_key == "a" ? "b" : "a"
          good_code = fx.fetch(opt_key)
          bad_code = fx.fetch("bad_#{opt_key}", fx.fetch(other_key))

          sol_path = File.join(tmp, "#{rule.rule_id}_#{opt_key}_good.rb")
          File.write(sol_path, good_code)
          gate_res = gate.call(rule_id: rule.rule_id, solution_path: sol_path)
          expect(gate_res.passed).to eq(true),
                                     "FunctionalGate failed for #{rule.rule_id}.#{opt_key}: #{gate_res.failure_reason}"

          good_grade = grade_snippet(tmp, rule, probe, opt_key, good_code)
          if probe.option(opt_key).grader == "human"
            expect(good_grade.status).to eq("pending_human"),
                                         "Expected pending_human for #{rule.rule_id}.#{opt_key}"
          else
            expect(good_grade.status).to eq("pass"),
                                         "False negative for #{rule.rule_id}.#{opt_key}: #{good_grade.failure_reason}"
            bad_grade = grade_snippet(tmp, rule, probe, opt_key, bad_code)
            expect(bad_grade.status).to eq("style_fail"),
                                        "False positive for #{rule.rule_id}.#{opt_key} on bad/cross-pole snippet"
          end
        end
      end
    end
  end

  it "rejects vacuous pass snippets on all 7 composite RuboCop + Prism options" do
    composite_cases = [
      %w[unless_keyword b],
      %w[ternary_vs_if_else_expression a],
      %w[case_dispatch_vs_if_elsif_comparisons a],
      %w[symbol_to_proc_vs_explicit_block a],
      %w[functional_folding_vs_imperative_accumulation a],
      %w[safe_navigation_chains_vs_explicit_nil_checks b],
      %w[named_match_data_and_english_globals_vs_perl_magic_vars a]
    ]

    Dir.mktmpdir do |tmp|
      composite_cases.each do |rule_id, opt_key|
        rule = rule_catalog.find_rule(rule_id)
        probe = probe_catalog.find!(rule_id)
        vacuous_code = fixtures.fetch(rule_id).fetch("vacuous_#{opt_key}")

        sol_path = File.join(tmp, "#{rule_id}_#{opt_key}_vacuous.rb")
        File.write(sol_path, vacuous_code)
        gate_res = gate.call(rule_id: rule_id, solution_path: sol_path)
        expect(gate_res.passed).to eq(true),
                                   "Vacuous fixture must pass FunctionalGate for #{rule_id}.#{opt_key}: " \
                                   "#{gate_res.failure_reason}"

        grade = grade_snippet(tmp, rule, probe, opt_key, vacuous_code)
        expect(grade.status).to eq("style_fail"),
                                "Vacuous pass was NOT rejected for #{rule_id}.#{opt_key}"
      end
    end
  end
end
