# frozen_string_literal: true

require "spec_helper"
require "tmpdir"

RSpec.describe ComprehensionCode::Benchmark::ComplianceGrader do
  subject(:grader) { described_class.new }

  def build_probe(rule_id, grader_a, grader_b)
    ComprehensionCode::Benchmark::Probe.new(
      rule_id: rule_id,
      category: "test",
      prompt: "prompt",
      options: {
        "a" => ComprehensionCode::Benchmark::ProbeOption.new(grader: grader_a, check: ""),
        "b" => ComprehensionCode::Benchmark::ProbeOption.new(grader: grader_b, check: "")
      }
    )
  end

  it "validates supported rubocop, prism, and composite probes and rejects human or unregistered prism probes" do
    expect { grader.validate_supported!(build_probe("stabby_lambda_vs_lambda_keyword", "rubocop", "rubocop")) }
      .not_to raise_error
    expect { grader.validate_supported!(build_probe("separate_select_map_vs_filter_map", "prism", "prism")) }
      .not_to raise_error
    expect { grader.validate_supported!(build_probe("ternary_vs_if_else_expression", "rubocop", "prism")) }
      .not_to raise_error

    expect { grader.validate_supported!(build_probe("r_human", "human", "human")) }
      .to raise_error(ComprehensionCode::CommandError, /human/)
    expect { grader.validate_supported!(build_probe("unregistered_rule", "rubocop", "prism")) }
      .to raise_error(ComprehensionCode::CommandError, /prism/)
  end

  it "dispatches rubocop, prism, and composite options through one language-agnostic interface" do
    Dir.mktmpdir do |dir|
      path = File.join(dir, "solution.rb")
      File.write(path, <<~RUBY)
        def f(order, rt)
          if order.subtotal >= 100
            0
          else
            rt.standard_rate(order.region)
          end
        end
      RUBY
      rule_opt_a = ComprehensionCode::RuleOption.new(
        key: "a", label: "a", policy: "p", code: "",
        rubocop: ComprehensionCode::RubocopConfig.new(
          mode: "builtin", cops: { "Style/OneLineConditional" => { "Enabled" => true } }
        )
      )
      probe_opt_a = ComprehensionCode::Benchmark::ProbeOption.new(grader: "rubocop", check: "")
      probe_opt_b = ComprehensionCode::Benchmark::ProbeOption.new(grader: "prism", check: "")

      res_a = grader.call(solution_path: path, rule_id: "ternary_vs_if_else_expression", option: "a",
                          probe_option: probe_opt_a, rule_option: rule_opt_a)
      res_b = grader.call(solution_path: path, rule_id: "ternary_vs_if_else_expression", option: "b",
                          probe_option: probe_opt_b, rule_option: rule_opt_a)

      expect(res_a.status).to eq("style_fail")
      expect(res_a.failure_reason).to include("Vacuous pass rejected")
      expect(res_b.status).to eq("pass")
    end
  end
end
