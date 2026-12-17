# frozen_string_literal: true

require "spec_helper"
require "tmpdir"

RSpec.describe ComprehensionCode::Benchmark::TrialExecutor do
  it "executes a trial in a sandbox, saves result to store, and supports --with-rubocop injection" do
    Dir.mktmpdir do |tmp|
      catalog = ComprehensionCode::RuleCatalog.load(File.expand_path("../../../data/rules/ruby_v1.yml", __dir__))
      probes = ComprehensionCode::Benchmark::ProbeCatalog.load(
        File.expand_path("../../../data/rules/probes_ruby_v1.yml", __dir__)
      )
      rule = catalog.find_rule("stabby_lambda_vs_lambda_keyword")
      probe = probes.find!("stabby_lambda_vs_lambda_keyword")
      script = File.join(tmp, "agent.rb")
      File.write(script, <<~RUBY)
        abort "missing .rubocop.yml" unless File.exist?(".rubocop.yml")
        File.write("solution.rb", "module CouponRules; def self.build_validator; ->(c, o) { !c.expired? && o.subtotal >= c.minimum_spend }; end; end\\n")
      RUBY
      target = ComprehensionCode::Benchmark::Target.new(name: "stub", command: "ruby #{script}", env: {})
      store = ComprehensionCode::Benchmark::RunStore.new(run_dir: File.join(tmp, "run"))
      executor = described_class.new(
        target: target, timeout: 10,
        gate: ComprehensionCode::Benchmark::FunctionalGate.new,
        grader: ComprehensionCode::Benchmark::ComplianceGrader.new,
        with_rubocop: true
      )

      result = executor.call(probe: probe, rule: rule, option: "a", trial: 2, store: store)

      expect(result.status).to eq("pass")
      expect(result.trial).to eq(2)
      expect(store.load_trials.keys).to eq([["stabby_lambda_vs_lambda_keyword", "a", 2]])
    end
  end
end
