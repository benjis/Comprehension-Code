# frozen_string_literal: true

require "spec_helper"

RSpec.describe ComprehensionCode::PolicyMarkdownRenderer do
  def build_option(key:, policy:, code:)
    ComprehensionCode::RuleOption.new(
      key: key,
      label: "Option #{key.upcase}",
      policy: policy,
      code: code,
      rubocop: ComprehensionCode::RubocopConfig.new(mode: "policy_only", cops: {})
    )
  end

  def build_rule(rule_id:, category:, policy_a:, policy_b:)
    ComprehensionCode::Rule.new(
      rule_id: rule_id,
      category: category,
      title: rule_id,
      options: {
        "a" => build_option(key: "a", policy: policy_a, code: "code_a"),
        "b" => build_option(key: "b", policy: policy_b, code: "code_b")
      }
    )
  end

  describe "#render" do
    it "capitalizes underscore-separated language names in the document title" do
      catalog = ComprehensionCode::RuleCatalog.new(
        version: 1,
        language: "ruby_on_rails",
        categories: [ComprehensionCode::Category.new(id: "flow", name: "Flow")],
        rules: [build_rule(rule_id: "r1", category: "flow", policy_a: "Prefer A.", policy_b: "Prefer B.")]
      )
      profile = ComprehensionCode::ProfileStore.new(
        language: "ruby_on_rails",
        file_path: "/tmp/ruby_on_rails_profile.yml",
        answers: { "r1" => "a" }
      )

      rendered = described_class.new(catalog: catalog, profile: profile).render
      expect(rendered).to include("# Ruby On Rails Implementation Policy")
      expect(rendered).to include("## Flow\n\n- Prefer A.")
    end
  end
end
