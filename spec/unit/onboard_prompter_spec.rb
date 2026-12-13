# frozen_string_literal: true

require "stringio"
require "spec_helper"

RSpec.describe ComprehensionCode::OnboardPrompter do
  def build_option(key:)
    ComprehensionCode::RuleOption.new(
      key: key,
      label: "Label #{key.upcase}",
      policy: "Policy #{key.upcase}.",
      code: "code_#{key}",
      rubocop: ComprehensionCode::RubocopConfig.new(mode: "policy_only", cops: {}).freeze
    )
  end

  def build_rule
    ComprehensionCode::Rule.new(
      rule_id: "r1",
      category: "style",
      title: "Sample Rule",
      options: { "a" => build_option(key: "a"), "b" => build_option(key: "b") }
    )
  end

  describe "#prompt" do
    it "displays rule details, reprompts on invalid input, and maps case-insensitive choices" do
      input = StringIO.new("bad\nN\n")
      output = StringIO.new
      prompter = described_class.new(input: input, output: output)

      choice = prompter.prompt(rule: build_rule, index: 1, total: 3)

      expect(choice).to eq("no_preference")
      expect(output.string).to include("[1/3] Sample Rule (r1)")
      expect(output.string).to include("Label A")
      expect(output.string).to include("code_a")
      expect(output.string).to include("Invalid choice")
    end

    it "returns :quit on q or EOF" do
      expect(described_class.new(input: StringIO.new("Q\n"), output: StringIO.new)
        .prompt(rule: build_rule, index: 1, total: 1)).to eq(:quit)
      expect(described_class.new(input: StringIO.new(""), output: StringIO.new)
        .prompt(rule: build_rule, index: 1, total: 1)).to eq(:quit)
    end
  end
end
