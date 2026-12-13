# frozen_string_literal: true

require "stringio"
require "tmpdir"
require "spec_helper"

RSpec.describe ComprehensionCode::ExportCommand do
  def build_option(key:, mode: "policy_only", cops: {})
    ComprehensionCode::RuleOption.new(
      key: key,
      label: "Option #{key.upcase}",
      policy: "Follow #{key.upcase}.",
      code: "code_#{key}",
      rubocop: ComprehensionCode::RubocopConfig.new(mode: mode, cops: cops).freeze
    )
  end

  def build_catalog
    category = ComprehensionCode::Category.new(id: "style", name: "Style")
    opt_a = build_option(key: "a", mode: "builtin", cops: { "Layout/LineLength" => { "Max" => 120 } })
    rule = ComprehensionCode::Rule.new(
      rule_id: "line_len", category: "style", title: "Line Length",
      options: { "a" => opt_a, "b" => build_option(key: "b") }
    )
    ComprehensionCode::RuleCatalog.new(version: 1, language: "ruby", categories: [category], rules: [rule])
  end

  describe "#call" do
    it "compiles both artifacts into out_dir and prints AGENTS.md and .rubocop.yml integration hints" do
      Dir.mktmpdir do |dir|
        catalog = build_catalog
        profile = ComprehensionCode::ProfileStore.new(
          language: "ruby",
          file_path: File.join(dir, "ruby_profile.yml"),
          answers: { "line_len" => "a" }
        )
        out_dir = File.join(dir, "exported")
        output = StringIO.new

        result = described_class.new(
          catalog: catalog,
          profile: profile,
          out_dir: out_dir,
          with_examples: true,
          output: output
        ).call

        policy_path = File.join(out_dir, "ruby_implementation_policy.md")
        rubocop_path = File.join(out_dir, ".rubocop_personal.yml")
        expect(result).to eq({ policy_path: policy_path, rubocop_path: rubocop_path })
        expect(File.read(policy_path)).to include("**Good:**")
        expect(File.read(rubocop_path)).to include("Layout/LineLength")
        expect(output.string).to include("AGENTS.md")
        expect(output.string).to include(policy_path)
        expect(output.string).to include("inherit_from")
        expect(output.string).to include(rubocop_path)
      end
    end

    it "falls back to profile directory when out_dir is nil and omits examples by default" do
      Dir.mktmpdir do |dir|
        catalog = build_catalog
        profile = ComprehensionCode::ProfileStore.new(
          language: "ruby",
          file_path: File.join(dir, "ruby_profile.yml"),
          answers: { "line_len" => "a" }
        )
        output = StringIO.new

        described_class.new(catalog: catalog, profile: profile, output: output).call

        policy_path = File.join(dir, "ruby_implementation_policy.md")
        expect(File.exist?(policy_path)).to be(true)
        expect(File.read(policy_path)).not_to include("**Good:**")
      end
    end
  end
end
