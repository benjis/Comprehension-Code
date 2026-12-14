# frozen_string_literal: true

require "stringio"
require "spec_helper"

RSpec.describe ComprehensionCode::OnboardPrompter do
  def build_option(key:, code: "code_#{key}")
    ComprehensionCode::RuleOption.new(
      key: key,
      label: "Label #{key.upcase}",
      policy: "Policy #{key.upcase}.",
      code: code,
      rubocop: ComprehensionCode::RubocopConfig.new(mode: "policy_only", cops: {}).freeze
    )
  end

  def build_rule(code_a: "code_a", code_b: "code_b")
    ComprehensionCode::Rule.new(
      rule_id: "r1",
      category: "style",
      title: "Sample Rule",
      options: { "a" => build_option(key: "a", code: code_a), "b" => build_option(key: "b", code: code_b) }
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

    it "includes category_name in the header when provided" do
      output = StringIO.new
      prompter = described_class.new(input: StringIO.new("a\n"), output: output)

      prompter.prompt(rule: build_rule, index: 1, total: 30, category_name: "Branching & Control Flow")

      expect(output.string).to include("[1/30] [Branching & Control Flow] Sample Rule (r1)")
    end

    it "indents every non-empty code line by 4 spaces, keeps blank lines empty, and strips trailing newlines" do
      multiline_a = "def foo\n  bar\n\n  baz\nend\n\n"
      output = StringIO.new
      prompter = described_class.new(input: StringIO.new("a\n"), output: output)

      prompter.prompt(rule: build_rule(code_a: multiline_a, code_b: "single_line\n"), index: 1, total: 1)

      expected_a = "  [a] Label A\n    def foo\n      bar\n\n      baz\n    end\n"
      expected_b = "  [b] Label B\n    single_line\nChoose "
      expect(output.string).to include(expected_a)
      expect(output.string).to include(expected_b)
    end

    it "highlights Option A in ANSI red and Option B in ANSI green when output is a TTY" do
      tty_output = StringIO.new
      tty_output.define_singleton_method(:tty?) { true }
      prompter = described_class.new(input: StringIO.new("a\n"), output: tty_output)

      prompter.prompt(rule: build_rule, index: 1, total: 1)

      expect(tty_output.string).to include("\e[31m  [a] Label A\n    code_a\e[0m")
      expect(tty_output.string).to include("\e[32m  [b] Label B\n    code_b\e[0m")
    end

    it "omits ANSI escape sequences when output is not a TTY" do
      output = StringIO.new
      prompter = described_class.new(input: StringIO.new("a\n"), output: output)

      prompter.prompt(rule: build_rule, index: 1, total: 1)

      expect(output.string).not_to match(/\e\[[0-9;]*m/)
    end

    it "returns :quit on q or EOF" do
      expect(described_class.new(input: StringIO.new("Q\n"), output: StringIO.new)
        .prompt(rule: build_rule, index: 1, total: 1)).to eq(:quit)
      expect(described_class.new(input: StringIO.new(""), output: StringIO.new)
        .prompt(rule: build_rule, index: 1, total: 1)).to eq(:quit)
    end
  end
end
