# frozen_string_literal: true

require "spec_helper"

RSpec.describe ComprehensionCode::RuleBuilder do
  let(:error_class) { Class.new(StandardError) }
  let(:builder) { described_class.new(category_ids: %w[branching clarity], error_class: error_class) }

  def valid_option_a
    {
      "label" => "A",
      "policy" => "Policy A",
      "code" => "code_a",
      "rubocop" => { "mode" => "policy_only", "cops" => {} }
    }
  end

  def valid_option_b
    {
      "label" => "B",
      "policy" => "Policy B",
      "code" => "code_b",
      "rubocop" => { "mode" => "partial", "cops" => { "Style/GuardClause" => { "Enabled" => false } } }
    }
  end

  def valid_options
    { "a" => valid_option_a, "b" => valid_option_b }
  end

  def valid_rule(rule_id: "r1", category: "branching", title: "Title 1")
    {
      "rule_id" => rule_id,
      "category" => category,
      "title" => title,
      "options" => valid_options
    }
  end

  describe "#build_all" do
    it "builds a frozen array of Rule objects in declaration order" do
      rules = builder.build_all([valid_rule(rule_id: "r1"), valid_rule(rule_id: "r2", category: "clarity")])

      expect(rules).to be_frozen
      expect(rules.map { |rule| rule.rule_id }).to eq(%w[r1 r2])
      expect(rules[0]).to be_a(ComprehensionCode::Rule)
      expect(rules[0].rule_id).to be_frozen
      expect(rules[0].category).to be_frozen
      expect(rules[0].title).to be_frozen
      expect(rules[0].options).to be_frozen
    end

    it "raises error_class when raw_rules is nil, non-Array, or empty" do
      [nil, {}, []].each do |bad_rules|
        expect { builder.build_all(bad_rules) }
          .to raise_error(error_class, /top-level 'rules' must be a non-empty Array/)
      end
    end

    it "raises error_class when a rule entry is not a Hash" do
      expect { builder.build_all(["not_a_hash"]) }
        .to raise_error(error_class, /rules\[0\] must be a Hash/)
    end

    it "raises error_class when rule_id is missing, non-String, or blank" do
      [nil, 123, "", "   "].each do |bad_id|
        expect { builder.build_all([valid_rule(rule_id: bad_id)]) }
          .to raise_error(error_class, /rules\[0\]\.rule_id must be a non-empty String/)
      end
    end

    it "raises error_class when rule_id is duplicated" do
      expect { builder.build_all([valid_rule(rule_id: "dup"), valid_rule(rule_id: "dup")]) }
        .to raise_error(error_class, /duplicate identifier 'dup' at rules\[1\]\.rule_id/)
    end

    it "raises error_class when category is blank or undeclared" do
      expect { builder.build_all([valid_rule(category: " ")]) }
        .to raise_error(error_class, /rule 'r1' \(rules\[0\]\)\.category must be a non-empty String/)

      expect { builder.build_all([valid_rule(category: "unknown")]) }
        .to raise_error(error_class, /rule 'r1' \(rules\[0\]\)\.category 'unknown' is not declared/)
    end

    it "raises error_class when title is missing or blank" do
      [nil, ""].each do |bad_title|
        expect { builder.build_all([valid_rule(title: bad_title)]) }
          .to raise_error(error_class, /rule 'r1' \(rules\[0\]\)\.title must be a non-empty String/)
      end
    end

    it "raises error_class when options fail validation" do
      bad_rule = valid_rule
      bad_rule["options"].delete("b")

      expect { builder.build_all([bad_rule]) }
        .to raise_error(error_class, /rule 'r1' \(rules\[0\]\)\.options must contain exactly keys a, b/)
    end
  end
end
