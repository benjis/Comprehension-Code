# frozen_string_literal: true

require "tmpdir"
require "yaml"
require "spec_helper"

RSpec.describe ComprehensionCode::OnboardLocale do
  let(:category) { ComprehensionCode::Category.new(id: "branching_and_flow", name: "Branching & Control Flow") }
  let(:option_a) do
    ComprehensionCode::RuleOption.new(
      key: "a",
      label: "Explicit if/else branches",
      policy: "Policy A.",
      code: "code_a",
      rubocop: ComprehensionCode::RubocopConfig.new(mode: "policy_only", cops: {}).freeze
    )
  end
  let(:rule) do
    ComprehensionCode::Rule.new(
      rule_id: "mutually_exclusive_branches",
      category: "branching_and_flow",
      title: "Mutually Exclusive Business Outcomes",
      options: { "a" => option_a, "b" => option_a }
    )
  end

  describe ".default" do
    it "returns an English locale without reading external files" do
      locale = described_class.default

      expect(locale.lang).to eq("en")
      expect(locale.category_name(category)).to eq("Branching & Control Flow")
      expect(locale.rule_title(rule)).to eq("Mutually Exclusive Business Outcomes")
      expect(locale.option_label(rule_id: rule.rule_id, option: option_a)).to eq("Explicit if/else branches")
      expect(locale.ui(:prompt_choice)).to eq("Choose [a/b/n(no_preference)/q(quit)]: ")
    end
  end

  describe ".load" do
    it "loads English locale without requiring a locale file" do
      locale = described_class.load(lang: "en", language: "ruby", locales_dir: "/nonexistent")

      expect(locale.lang).to eq("en")
      expect(locale.ui(:invalid_choice)).to eq("Invalid choice. Enter a, b, n, or q: ")
    end

    it "loads Chinese locale from ruby_v1_zh.yml and translates categories, rules, options, and UI prompts" do
      locale = described_class.load(lang: "zh", language: "ruby", version: 1)

      expect(locale.lang).to eq("zh")
      expect(locale.category_name(category)).to eq("分支与控制流")
      expect(locale.rule_title(rule)).to eq("互斥业务结果的表达")
      expect(locale.option_label(rule_id: rule.rule_id, option: option_a)).to eq("显式 if/else 分支")
      expect(locale.ui(:prompt_choice)).to eq("请选择 [a/b/n(无偏好)/q(退出)]: ")
    end

    it "resolves custom versioned locale filenames such as ruby_v2_zh.yml" do
      Dir.mktmpdir do |dir|
        File.write(
          File.join(dir, "ruby_v2_zh.yml"),
          YAML.dump("ui" => { "prompt_choice" => "v2 prompt: " })
        )

        locale = described_class.load(lang: "zh", language: "ruby", version: 2, locales_dir: dir)

        expect(locale.ui(:prompt_choice)).to eq("v2 prompt: ")
      end
    end

    it "falls back to base catalog strings when IDs are absent from the locale file" do
      unknown_category = ComprehensionCode::Category.new(id: "custom_cat", name: "Custom Cat")
      unknown_rule = ComprehensionCode::Rule.new(
        rule_id: "custom_rule",
        category: "custom_cat",
        title: "Custom Title",
        options: { "a" => option_a, "b" => option_a }
      )

      locale = described_class.load(lang: "zh", language: "ruby")

      expect(locale.category_name(unknown_category)).to eq("Custom Cat")
      expect(locale.rule_title(unknown_rule)).to eq("Custom Title")
      expect(locale.option_label(rule_id: "custom_rule", option: option_a)).to eq("Explicit if/else branches")
    end

    it "raises CommandError for unsupported, nil, or blank languages" do
      ["fr", "zh-CN", "", "   ", nil].each do |bad_lang|
        expect do
          described_class.load(lang: bad_lang, language: "ruby")
        end.to raise_error(ComprehensionCode::CommandError, /Unsupported language/i)
      end
    end

    it "raises CommandError when the zh locale file is missing or malformed YAML" do
      Dir.mktmpdir do |dir|
        expect do
          described_class.load(lang: "zh", language: "ruby", locales_dir: dir)
        end.to raise_error(ComprehensionCode::CommandError, /locale file/i)

        File.write(File.join(dir, "ruby_v1_zh.yml"), "not: [valid")
        expect do
          described_class.load(lang: "zh", language: "ruby", locales_dir: dir)
        end.to raise_error(ComprehensionCode::CommandError, /locale file/i)

        File.write(File.join(dir, "ruby_v1_zh.yml"), YAML.dump(["unexpected_array"]))
        expect do
          described_class.load(lang: "zh", language: "ruby", locales_dir: dir)
        end.to raise_error(ComprehensionCode::CommandError, /locale file/i)
      end
    end
  end
end
