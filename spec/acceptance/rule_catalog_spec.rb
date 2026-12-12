# frozen_string_literal: true

require "tmpdir"
require "yaml"
require "spec_helper"

RSpec.describe ComprehensionCode::RuleCatalog do
  let(:catalog_path) { File.expand_path("../../data/rules/ruby_v1.yml", __dir__) }

  def write_temp_yaml(dir:, content:)
    path = File.join(dir, "catalog.yml")
    File.write(path, content)
    path
  end

  def valid_option_a
    {
      "label" => "显式 if/else 分支",
      "policy" => "Use explicit if/else.",
      "code" => "if ok?\n  a\nelse\n  b\nend",
      "rubocop" => { "mode" => "partial", "cops" => { "Style/GuardClause" => { "Enabled" => false } } }
    }
  end

  def valid_option_b
    {
      "label" => "Early Return",
      "policy" => "Use guard clauses.",
      "code" => "return b unless ok?",
      "rubocop" => { "mode" => "policy_only", "cops" => {} }
    }
  end

  def valid_rule
    {
      "rule_id" => "mutually_exclusive_branches",
      "category" => "branching_and_flow",
      "title" => "互斥业务结果的表达",
      "options" => { "a" => valid_option_a, "b" => valid_option_b }
    }
  end

  def valid_payload
    {
      "version" => 1,
      "language" => "ruby",
      "categories" => [
        { "id" => "branching_and_flow", "name" => "Branching & Control Flow" },
        { "id" => "idioms_and_clarity", "name" => "Idioms & Clarity" }
      ],
      "rules" => [valid_rule]
    }
  end

  def load_from_payload(payload)
    Dir.mktmpdir do |dir|
      path = write_temp_yaml(dir: dir, content: YAML.dump(payload))
      described_class.load(path)
    end
  end

  describe "loading data/rules/ruby_v1.yml" do
    it "loads all 5 categories and 30 rules without validation errors" do
      catalog = described_class.load(catalog_path)

      expect(catalog.version).to eq(1)
      expect(catalog.language).to eq("ruby")
      expect(catalog.categories.map { |cat| cat.id }).to eq(
        %w[
          branching_and_flow
          conditions_and_truthiness
          abstraction_and_methods
          data_flow_and_collections
          idioms_and_clarity
        ]
      )
      expect(catalog.rules.size).to eq(30)
      expect(catalog.rule_ids.size).to eq(30)
    end

    it "builds immutable domain objects with expected attributes" do
      catalog = described_class.load(catalog_path)
      rule = catalog.find_rule("mutually_exclusive_branches")

      expect(rule).to be_a(ComprehensionCode::Rule)
      expect(rule.category).to eq("branching_and_flow")
      expect(rule.options.keys).to eq(%w[a b])
      expect(rule.options["a"]).to be_a(ComprehensionCode::RuleOption)
      expect(rule.options["a"].rubocop).to be_a(ComprehensionCode::RubocopConfig)
      expect(rule.options["a"].rubocop.mode).to eq("partial")
      expect(rule.options["a"].rubocop.cops).to eq({ "Style/GuardClause" => { "Enabled" => false } })
    end
  end

  describe "query interface and immutability" do
    it "supports find_rule, find_rules_by_category, and rule_ids in declaration order" do
      catalog = described_class.load(catalog_path)

      expect(catalog.find_rule("nonexistent")).to be_nil
      branching = catalog.find_rules_by_category("branching_and_flow")
      expect(branching.map { |rule| rule.rule_id }).to eq(
        %w[
          mutually_exclusive_branches
          modifier_if_usage
          unless_keyword
          empty_line_after_guard_clause
          case_indentation_and_structure
        ]
      )
      expect(catalog.find_rules_by_category("unknown_category")).to eq([])
    end

    it "freezes returned collections and nested RuboCop hashes" do
      catalog = described_class.load(catalog_path)
      rule = catalog.find_rule("mutually_exclusive_branches")

      expect(catalog.categories).to be_frozen
      expect(catalog.rules).to be_frozen
      expect(catalog.rule_ids).to be_frozen
      expect(catalog.find_rules_by_category("branching_and_flow")).to be_frozen
      expect(rule.options).to be_frozen
      expect(rule.options["a"].rubocop.cops).to be_frozen
      expect(rule.options["a"].rubocop.cops["Style/GuardClause"]).to be_frozen
    end
  end

  describe "file and YAML parsing errors" do
    it "raises ValidationError when file does not exist" do
      expect { described_class.load("/nonexistent/path/catalog.yml") }
        .to raise_error(ComprehensionCode::RuleCatalog::ValidationError, /nonexistent/)
    end

    it "raises ValidationError when YAML syntax is invalid" do
      Dir.mktmpdir do |dir|
        path = write_temp_yaml(dir: dir, content: "version: 1\nrules: [\n")
        expect { described_class.load(path) }
          .to raise_error(ComprehensionCode::RuleCatalog::ValidationError, /YAML/i)
      end
    end

    it "raises ValidationError when top-level YAML node is not a Hash" do
      Dir.mktmpdir do |dir|
        path = write_temp_yaml(dir: dir, content: "- just_an_array\n")
        expect { described_class.load(path) }
          .to raise_error(ComprehensionCode::RuleCatalog::ValidationError, /top-level/i)
      end
    end
  end

  describe "top-level metadata validation" do
    it "rejects non-positive or non-integer version" do
      payload = valid_payload
      payload["version"] = 0

      expect { load_from_payload(payload) }
        .to raise_error(ComprehensionCode::RuleCatalog::ValidationError, /version/)
    end

    it "rejects blank language" do
      payload = valid_payload
      payload["language"] = "   "

      expect { load_from_payload(payload) }
        .to raise_error(ComprehensionCode::RuleCatalog::ValidationError, /language/)
    end
  end

  describe "categories validation" do
    it "rejects missing or empty categories" do
      payload = valid_payload
      payload["categories"] = []

      expect { load_from_payload(payload) }
        .to raise_error(ComprehensionCode::RuleCatalog::ValidationError, /categories/)
    end

    it "rejects duplicate category id" do
      payload = valid_payload
      payload["categories"] << { "id" => "branching_and_flow", "name" => "Duplicate" }

      expect { load_from_payload(payload) }
        .to raise_error(ComprehensionCode::RuleCatalog::ValidationError, /branching_and_flow/)
    end

    it "rejects category missing name" do
      payload = valid_payload
      payload["categories"][0]["name"] = ""

      expect { load_from_payload(payload) }
        .to raise_error(ComprehensionCode::RuleCatalog::ValidationError, /categories\[0\].*name/)
    end
  end

  describe "rules validation" do
    it "rejects missing or duplicate rule_id" do
      payload = valid_payload
      payload["rules"] << Marshal.load(Marshal.dump(payload["rules"][0]))

      expect { load_from_payload(payload) }
        .to raise_error(ComprehensionCode::RuleCatalog::ValidationError, /mutually_exclusive_branches/)
    end

    it "rejects rule referencing undeclared category" do
      payload = valid_payload
      payload["rules"][0]["category"] = "unknown_cat"

      expect { load_from_payload(payload) }
        .to raise_error(ComprehensionCode::RuleCatalog::ValidationError, /unknown_cat/)
    end

    it "rejects rule with blank title" do
      payload = valid_payload
      payload["rules"][0]["title"] = " "

      expect { load_from_payload(payload) }
        .to raise_error(ComprehensionCode::RuleCatalog::ValidationError, /title/)
    end

    it "rejects rule missing option b or having extra option c" do
      missing_b = valid_payload
      missing_b["rules"][0]["options"].delete("b")
      expect { load_from_payload(missing_b) }
        .to raise_error(ComprehensionCode::RuleCatalog::ValidationError, /options/)

      extra_c = valid_payload
      extra_c["rules"][0]["options"]["c"] = Marshal.load(Marshal.dump(extra_c["rules"][0]["options"]["b"]))
      expect { load_from_payload(extra_c) }
        .to raise_error(ComprehensionCode::RuleCatalog::ValidationError, /options/)
    end
  end

  describe "options and rubocop validation" do
    it "rejects option with blank label, policy, or code" do
      payload = valid_payload
      payload["rules"][0]["options"]["a"]["policy"] = ""

      expect { load_from_payload(payload) }
        .to raise_error(ComprehensionCode::RuleCatalog::ValidationError, /option 'a'.*policy/)
    end

    it "rejects invalid rubocop.mode" do
      payload = valid_payload
      payload["rules"][0]["options"]["a"]["rubocop"]["mode"] = "custom"

      expect { load_from_payload(payload) }
        .to raise_error(ComprehensionCode::RuleCatalog::ValidationError, /rubocop\.mode/)
    end

    it "rejects empty cops when rubocop.mode is builtin or partial" do
      payload = valid_payload
      payload["rules"][0]["options"]["a"]["rubocop"]["mode"] = "builtin"
      payload["rules"][0]["options"]["a"]["rubocop"]["cops"] = {}

      expect { load_from_payload(payload) }
        .to raise_error(ComprehensionCode::RuleCatalog::ValidationError, /rubocop\.cops/)
    end

    it "rejects non-empty cops when rubocop.mode is policy_only" do
      payload = valid_payload
      payload["rules"][0]["options"]["b"]["rubocop"]["cops"] = { "Style/GuardClause" => { "Enabled" => true } }

      expect { load_from_payload(payload) }
        .to raise_error(ComprehensionCode::RuleCatalog::ValidationError, /policy_only/)
    end
  end
end
