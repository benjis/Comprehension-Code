# frozen_string_literal: true

require "spec_helper"
require "tmpdir"

RSpec.describe ComprehensionCode::Benchmark::FunctionalGate do
  let(:specs_dir) { File.expand_path("../../../benchmark/specs", __dir__) }
  subject(:gate) { described_class.new(specs_dir: specs_dir) }

  it "passes when solution.rb satisfies the static probe spec" do
    Dir.mktmpdir do |dir|
      solution_path = File.join(dir, "solution.rb")
      File.write(solution_path, <<~RUBY)
        module CouponRules
          def self.build_validator
            ->(coupon, order) { !coupon.expired? && order.subtotal >= coupon.minimum_spend }
          end
        end
      RUBY

      result = gate.call(rule_id: "stabby_lambda_vs_lambda_keyword", solution_path: solution_path)

      expect(result.passed).to eq(true)
      expect(result.failure_reason).to be_nil
    end
  end

  it "fails with failure_reason when solution.rb has wrong behavior or SyntaxError" do
    Dir.mktmpdir do |dir|
      solution_path = File.join(dir, "solution.rb")
      File.write(solution_path, "module CouponRules; def self.build_validator; ->(_, _) { false }; end; end\n")

      result = gate.call(rule_id: "stabby_lambda_vs_lambda_keyword", solution_path: solution_path)
      expect(result.passed).to eq(false)
      expect(result.failure_reason).not_to be_empty

      File.write(solution_path, "def broken(\n")
      syntax_result = gate.call(rule_id: "stabby_lambda_vs_lambda_keyword", solution_path: solution_path)
      expect(syntax_result.passed).to eq(false)
    end
  end

  it "resolves spec_path and raises CommandError if spec file is missing" do
    expect { gate.spec_path!("nonexistent_probe") }.to raise_error(ComprehensionCode::CommandError)
  end
end
