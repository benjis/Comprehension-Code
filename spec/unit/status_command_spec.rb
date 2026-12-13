# frozen_string_literal: true

require "stringio"
require "spec_helper"

RSpec.describe ComprehensionCode::StatusCommand do
  def build_option(key:)
    ComprehensionCode::RuleOption.new(
      key: key,
      label: "Option #{key.upcase}",
      policy: "Policy #{key.upcase}.",
      code: key,
      rubocop: ComprehensionCode::RubocopConfig.new(mode: "policy_only", cops: {}).freeze
    )
  end

  def build_rule(rule_id:, category:)
    options = { "a" => build_option(key: "a"), "b" => build_option(key: "b") }
    ComprehensionCode::Rule.new(rule_id: rule_id, category: category, title: rule_id, options: options)
  end

  def build_catalog
    categories = [
      ComprehensionCode::Category.new(id: "flow", name: "Branching & Flow"),
      ComprehensionCode::Category.new(id: "clarity", name: "Idioms & Clarity")
    ]
    rules = [
      build_rule(rule_id: "r1", category: "flow"),
      build_rule(rule_id: "r2", category: "flow"),
      build_rule(rule_id: "r3", category: "clarity")
    ]
    ComprehensionCode::RuleCatalog.new(version: 1, language: "ruby", categories: categories, rules: rules)
  end

  describe "#call" do
    it "prints overall counts, per-category progress, and profile/artifact paths" do
      catalog = build_catalog
      profile = ComprehensionCode::ProfileStore.new(
        language: "ruby",
        file_path: "/tmp/policies/ruby_profile.yml",
        answers: { "r1" => "a", "r3" => "no_preference", "orphaned_rule" => "b" }
      )
      output = StringIO.new

      described_class.new(catalog: catalog, profile: profile, output: output).call

      text = output.string
      expect(text).to include("Total: 3")
      expect(text).to include("Answered: 1")
      expect(text).to include("No Preference: 1")
      expect(text).to include("Pending: 1")
      expect(text).to include("Branching & Flow: 1/2")
      expect(text).to include("Idioms & Clarity: 1/1")
      expect(text).to include("/tmp/policies/ruby_profile.yml")
      expect(text).to include("/tmp/policies/ruby_implementation_policy.md")
      expect(text).to include("/tmp/policies/.rubocop_personal.yml")
    end

    it "handles an empty profile with all rules pending" do
      catalog = build_catalog
      profile = ComprehensionCode::ProfileStore.new(
        language: "ruby",
        file_path: "/tmp/policies/ruby_profile.yml",
        answers: {}
      )
      output = StringIO.new

      described_class.new(catalog: catalog, profile: profile, output: output).call

      text = output.string
      expect(text).to include("Total: 3")
      expect(text).to include("Answered: 0")
      expect(text).to include("No Preference: 0")
      expect(text).to include("Pending: 3")
    end
  end
end
