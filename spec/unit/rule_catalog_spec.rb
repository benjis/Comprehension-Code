# frozen_string_literal: true

require "spec_helper"

RSpec.describe ComprehensionCode::RuleCatalog do
  let(:categories) do
    [
      ComprehensionCode::Category.new(id: "branching", name: "Branching"),
      ComprehensionCode::Category.new(id: "clarity", name: "Clarity")
    ]
  end

  let(:option_a) do
    ComprehensionCode::RuleOption.new(
      key: "a",
      label: "Explicit",
      policy: "Use explicit branching.",
      code: "if ok?\n  a\nelse\n  b\nend",
      rubocop: ComprehensionCode::RubocopConfig.new(mode: "policy_only", cops: {}.freeze)
    )
  end

  let(:option_b) do
    ComprehensionCode::RuleOption.new(
      key: "b",
      label: "Guard",
      policy: "Use guard clauses.",
      code: "return b unless ok?",
      rubocop: ComprehensionCode::RubocopConfig.new(
        mode: "builtin",
        cops: { "Style/GuardClause" => { "Enabled" => true } }
      )
    )
  end

  let(:rule_one) do
    ComprehensionCode::Rule.new(
      rule_id: "rule_one",
      category: "branching",
      title: "Rule One",
      options: { "a" => option_a, "b" => option_b }.freeze
    )
  end

  let(:rule_two) do
    ComprehensionCode::Rule.new(
      rule_id: "rule_two",
      category: "clarity",
      title: "Rule Two",
      options: { "a" => option_a, "b" => option_b }.freeze
    )
  end

  let(:rule_three) do
    ComprehensionCode::Rule.new(
      rule_id: "rule_three",
      category: "branching",
      title: "Rule Three",
      options: { "a" => option_a, "b" => option_b }.freeze
    )
  end

  describe "ValidationError" do
    it "inherits from StandardError" do
      expect(described_class::ValidationError.superclass).to eq(StandardError)
    end
  end

  describe "#initialize and readers" do
    it "stores attributes and duplicates and freezes language, categories, and rules" do
      language = +"ruby"
      source_categories = categories.dup
      source_rules = [rule_one, rule_two]

      catalog = described_class.new(
        version: 1,
        language: language,
        categories: source_categories,
        rules: source_rules
      )

      language << "_mutated"
      source_categories.clear
      source_rules.clear

      expect(catalog.version).to eq(1)
      expect(catalog.language).to eq("ruby")
      expect(catalog.language).to be_frozen
      expect(catalog.categories).to eq(categories)
      expect(catalog.categories).to be_frozen
      expect(catalog.rules).to eq([rule_one, rule_two])
      expect(catalog.rules).to be_frozen
    end
  end

  describe "#find_rule" do
    subject(:catalog) do
      described_class.new(
        version: 1,
        language: "ruby",
        categories: categories,
        rules: [rule_one, rule_two]
      )
    end

    it "returns the matching Rule for an existing rule_id" do
      expect(catalog.find_rule("rule_two")).to eq(rule_two)
    end

    it "returns nil when rule_id does not exist or is nil" do
      expect(catalog.find_rule("missing")).to be_nil
      expect(catalog.find_rule(nil)).to be_nil
    end
  end

  describe "#find_category" do
    subject(:catalog) do
      described_class.new(
        version: 1,
        language: "ruby",
        categories: categories,
        rules: [rule_one, rule_two]
      )
    end

    it "returns the matching Category for an existing category_id" do
      expect(catalog.find_category("clarity")).to eq(categories[1])
    end

    it "returns nil when category_id does not exist or is nil" do
      expect(catalog.find_category("missing")).to be_nil
      expect(catalog.find_category(nil)).to be_nil
    end
  end

  describe "#find_rules_by_category" do
    subject(:catalog) do
      described_class.new(
        version: 1,
        language: "ruby",
        categories: categories,
        rules: [rule_one, rule_two, rule_three]
      )
    end

    it "returns matching rules in declaration order as a frozen array" do
      result = catalog.find_rules_by_category("branching")

      expect(result).to eq([rule_one, rule_three])
      expect(result).to be_frozen
    end

    it "returns an empty frozen array for an unknown category" do
      result = catalog.find_rules_by_category("unknown")

      expect(result).to eq([])
      expect(result).to be_frozen
    end
  end

  describe "#rule_ids" do
    it "returns a frozen array of rule_ids in declaration order" do
      catalog = described_class.new(
        version: 1,
        language: "ruby",
        categories: categories,
        rules: [rule_two, rule_one, rule_three]
      )

      ids = catalog.rule_ids

      expect(ids).to eq(%w[rule_two rule_one rule_three])
      expect(ids).to be_frozen
    end

    it "returns an empty frozen array when rules is empty" do
      catalog = described_class.new(
        version: 1,
        language: "ruby",
        categories: categories,
        rules: []
      )

      expect(catalog.rule_ids).to eq([])
      expect(catalog.rule_ids).to be_frozen
    end
  end
end
