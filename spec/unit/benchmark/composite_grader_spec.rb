# frozen_string_literal: true

require "spec_helper"
require "tmpdir"

RSpec.describe ComprehensionCode::Benchmark::CompositeGrader do
  subject(:grader) { described_class.new }

  let(:symbol_proc_config) do
    ComprehensionCode::RubocopConfig.new(mode: "builtin", cops: { "Style/SymbolProc" => { "Enabled" => true } })
  end

  it "passes only when both isolated RuboCop and Prism existence check pass" do
    Dir.mktmpdir do |dir|
      path = File.join(dir, "solution.rb")
      File.write(path, "def f(users)\n  users.select(&:active?).map(&:email)\nend\n")

      res = grader.call(solution_path: path, rule_id: "symbol_to_proc_vs_explicit_block",
                        option: "a", rubocop_config: symbol_proc_config)
      expect(res.status).to eq("pass")
    end
  end

  it "short-circuits on RuboCop failure without overriding with Prism reason" do
    Dir.mktmpdir do |dir|
      path = File.join(dir, "solution.rb")
      File.write(path, "def f(users)\n  users.map { |u| u.email }\nend\n")

      res = grader.call(solution_path: path, rule_id: "symbol_to_proc_vs_explicit_block",
                        option: "a", rubocop_config: symbol_proc_config)
      expect(res.status).to eq("style_fail")
      expect(res.failure_reason).to include("Style/SymbolProc")
      expect(res.failure_reason).not_to include("Vacuous pass")
    end
  end

  it "rejects vacuous pass when RuboCop has 0 offenses but target construct is absent" do
    Dir.mktmpdir do |dir|
      path = File.join(dir, "solution.rb")
      File.write(path, <<~RUBY)
        def f(users)
          res = []
          for u in users
            res << u.email if u.active?
          end
          res
        end
      RUBY

      res = grader.call(solution_path: path, rule_id: "symbol_to_proc_vs_explicit_block",
                        option: "a", rubocop_config: symbol_proc_config)
      expect(res.status).to eq("style_fail")
      expect(res.failure_reason).to include("Vacuous pass rejected")
    end
  end
end
