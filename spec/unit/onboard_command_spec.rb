# frozen_string_literal: true

require "stringio"
require "tmpdir"
require "spec_helper"

RSpec.describe ComprehensionCode::OnboardCommand do
  def build_option(key:)
    ComprehensionCode::RuleOption.new(
      key: key,
      label: "Label #{key.upcase}",
      policy: "Policy #{key.upcase}.",
      code: "sample_#{key}",
      rubocop: ComprehensionCode::RubocopConfig.new(mode: "policy_only", cops: {}).freeze
    )
  end

  def build_rule(rule_id:, title:)
    ComprehensionCode::Rule.new(
      rule_id: rule_id,
      category: "style",
      title: title,
      options: { "a" => build_option(key: "a"), "b" => build_option(key: "b") }
    )
  end

  def build_catalog
    category = ComprehensionCode::Category.new(id: "style", name: "Style")
    rules = [
      build_rule(rule_id: "r1", title: "First Rule"),
      build_rule(rule_id: "r2", title: "Second Rule")
    ]
    ComprehensionCode::RuleCatalog.new(version: 1, language: "ruby", categories: [category], rules: rules)
  end

  describe "#call" do
    it "raises CommandError when both all and rule_id are provided" do
      Dir.mktmpdir do |dir|
        catalog = build_catalog
        profile = ComprehensionCode::ProfileStore.load(language: "ruby", base_dir: dir)

        expect do
          described_class.new(catalog: catalog, profile: profile, all: true, rule_id: "r1").call
        end.to raise_error(ComprehensionCode::CommandError, /cannot combine/i)
      end
    end

    it "raises CommandError when rule_id does not exist in catalog" do
      Dir.mktmpdir do |dir|
        catalog = build_catalog
        profile = ComprehensionCode::ProfileStore.load(language: "ruby", base_dir: dir)

        expect do
          described_class.new(catalog: catalog, profile: profile, rule_id: "unknown_id").call
        end.to raise_error(ComprehensionCode::CommandError, /unknown_id/)
      end
    end

    it "records answers incrementally, saves on each step, and exports on completion" do
      Dir.mktmpdir do |dir|
        catalog = build_catalog
        profile = ComprehensionCode::ProfileStore.load(language: "ruby", base_dir: dir)
        profile.record(rule_id: "r1", choice: "a")
        profile.save

        input = StringIO.new("invalid\nN\n")
        output = StringIO.new
        prompter = ComprehensionCode::OnboardPrompter.new(input: input, output: output)

        described_class.new(catalog: catalog, profile: profile, prompter: prompter).call

        expect(output.string).to include("Second Rule")
        expect(output.string).not_to include("First Rule")
        expect(output.string).to match(/invalid/i)
        expect(profile.choice_for("r2")).to eq("no_preference")
        expect(File.exist?(File.join(dir, "ruby_implementation_policy.md"))).to be(true)
        expect(File.exist?(File.join(dir, ".rubocop_personal.yml"))).to be(true)
      end
    end

    it "preserves progress and skips export when user quits with q" do
      Dir.mktmpdir do |dir|
        catalog = build_catalog
        profile = ComprehensionCode::ProfileStore.load(language: "ruby", base_dir: dir)
        input = StringIO.new("b\nq\n")
        output = StringIO.new
        prompter = ComprehensionCode::OnboardPrompter.new(input: input, output: output)

        described_class.new(catalog: catalog, profile: profile, prompter: prompter).call

        reloaded = ComprehensionCode::ProfileStore.load(language: "ruby", base_dir: dir)
        expect(reloaded.choice_for("r1")).to eq("b")
        expect(reloaded.choice_for("r2")).to be_nil
        expect(File.exist?(File.join(dir, ".rubocop_personal.yml"))).to be(false)
      end
    end

    it "passes localized category_name from prompter.locale and uses localized UI feedback" do
      Dir.mktmpdir do |dir|
        catalog = build_catalog
        profile = ComprehensionCode::ProfileStore.load(language: "ruby", base_dir: dir)
        locale = ComprehensionCode::OnboardLocale.load(lang: "zh", language: "ruby")
        output = StringIO.new
        prompter = ComprehensionCode::OnboardPrompter.new(
          input: StringIO.new("q\n"),
          output: output,
          locale: locale
        )

        described_class.new(catalog: catalog, profile: profile, prompter: prompter).call

        expect(output.string).to include("[1/2] [Style] First Rule (r1)")
        expect(output.string).to include("进度已保存，退出引导会话。")
      end
    end
  end
end
