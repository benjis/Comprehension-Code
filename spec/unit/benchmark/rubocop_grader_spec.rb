# frozen_string_literal: true

require "spec_helper"
require "tmpdir"

RSpec.describe ComprehensionCode::Benchmark::RubocopGrader do
  subject(:grader) { described_class.new }

  it "returns pass when solution.rb has 0 offenses under isolated single-cop config" do
    Dir.mktmpdir do |dir|
      solution_path = File.join(dir, "solution.rb")
      # Deliberately omit frozen_string_literal and use single quotes to verify DisabledByDefault: true isolates cops
      File.write(solution_path, "def f; ->(x) { 'ok' }; end\n")
      config = ComprehensionCode::RubocopConfig.new(
        mode: "builtin",
        cops: { "Style/Lambda" => { "Enabled" => true, "EnforcedStyle" => "literal" } }
      )

      result = grader.call(solution_path: solution_path, rubocop_config: config)

      expect(result.status).to eq("pass")
      expect(result.offenses_count).to eq(0)
      expect(result.failure_reason).to be_nil
    end
  end

  it "returns style_fail with offense details when solution.rb violates the active cop" do
    Dir.mktmpdir do |dir|
      solution_path = File.join(dir, "solution.rb")
      File.write(solution_path, "def f\n  lambda { |x| x }\nend\n")
      config = ComprehensionCode::RubocopConfig.new(
        mode: "builtin",
        cops: { "Style/Lambda" => { "Enabled" => true, "EnforcedStyle" => "literal" } }
      )

      result = grader.call(solution_path: solution_path, rubocop_config: config)

      expect(result.status).to eq("style_fail")
      expect(result.offenses_count).to be >= 1
      expect(result.failure_reason).to include("Style/Lambda")
    end
  end
end
