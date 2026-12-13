# frozen_string_literal: true

require "spec_helper"

RSpec.describe ComprehensionCode::RubocopConfigMerger do
  def build_catalog(rules:, language: "ruby")
    category = ComprehensionCode::Category.new(id: "style", name: "Style")
    ComprehensionCode::RuleCatalog.new(
      version: 1,
      language: language,
      categories: [category],
      rules: rules
    )
  end

  def build_rule(rule_id:, options_map:)
    options = options_map.transform_keys(&:to_s).each_with_object({}) do |(key, spec), acc|
      acc[key] = ComprehensionCode::RuleOption.new(
        key: key,
        label: "Option #{key}",
        policy: "Policy #{key}",
        code: "code_#{key}",
        rubocop: ComprehensionCode::RubocopConfig.new(mode: spec[:mode], cops: spec[:cops]).freeze
      )
    end
    ComprehensionCode::Rule.new(rule_id: rule_id, category: "style", title: rule_id, options: options)
  end

  def build_profile(answers:, language: "ruby")
    ComprehensionCode::ProfileStore.new(
      language: language,
      file_path: "/tmp/nonexistent_profile.yml",
      answers: answers
    )
  end

  describe "#merge" do
    it "collects builtin and partial cops while skipping unanswered, no_preference, and policy_only rules" do
      catalog = build_catalog(
        rules: [
          build_rule(
            rule_id: "r1",
            options_map: {
              a: { mode: "builtin", cops: { "Style/GuardClause" => { "Enabled" => true } } },
              b: { mode: "policy_only", cops: {} }
            }
          ),
          build_rule(
            rule_id: "r2",
            options_map: {
              a: { mode: "partial", cops: { "Style/UnlessElse" => { "Enabled" => false } } },
              b: { mode: "builtin", cops: { "Style/UnlessElse" => { "Enabled" => true } } }
            }
          ),
          build_rule(
            rule_id: "r3",
            options_map: {
              a: { mode: "policy_only", cops: {} },
              b: { mode: "builtin", cops: { "Style/NegatedIf" => { "Enabled" => true } } }
            }
          ),
          build_rule(
            rule_id: "r4",
            options_map: {
              a: { mode: "builtin", cops: { "Style/TrivialAccessors" => { "Enabled" => true } } },
              b: { mode: "policy_only", cops: {} }
            }
          )
        ]
      )
      profile = build_profile(
        answers: { "r1" => "a", "r2" => "a", "r3" => "a", "r4" => "no_preference", "orphan" => "a" }
      )

      merged = described_class.new(catalog: catalog, profile: profile).merge

      expect(merged).to eq(
        "Style/GuardClause" => { "Enabled" => true },
        "Style/UnlessElse" => { "Enabled" => false }
      )
    end

    it "deep-merges distinct keys and identical values for the same Cop without mutating inputs" do
      first_cops = {
        "Style/CollectionMethods" => {
          "Enabled" => true,
          "PreferredMethods" => { "collect" => "map" }.freeze
        }.freeze
      }.freeze
      second_cops = {
        "Style/CollectionMethods" => {
          "Enabled" => true,
          "PreferredMethods" => { "collect" => "map", "inject" => "reduce" }.freeze
        }.freeze
      }.freeze

      catalog = build_catalog(
        rules: [
          build_rule(
            rule_id: "r1",
            options_map: { a: { mode: "builtin", cops: first_cops }, b: { mode: "policy_only", cops: {} } }
          ),
          build_rule(
            rule_id: "r2",
            options_map: { a: { mode: "builtin", cops: second_cops }, b: { mode: "policy_only", cops: {} } }
          )
        ]
      )
      profile = build_profile(answers: { "r1" => "a", "r2" => "a" })

      merged = described_class.new(catalog: catalog, profile: profile).merge

      expect(merged).to eq(
        "Style/CollectionMethods" => {
          "Enabled" => true,
          "PreferredMethods" => { "collect" => "map", "inject" => "reduce" }
        }
      )
      expect(first_cops["Style/CollectionMethods"]["PreferredMethods"]).to eq("collect" => "map")
    end

    it "raises RubocopConfigConflictError when nested parameter values conflict" do
      catalog = build_catalog(
        rules: [
          build_rule(
            rule_id: "prefer_map",
            options_map: {
              a: {
                mode: "builtin",
                cops: { "Style/CollectionMethods" => { "PreferredMethods" => { "collect" => "map" } } }
              },
              b: { mode: "policy_only", cops: {} }
            }
          ),
          build_rule(
            rule_id: "prefer_collect",
            options_map: {
              a: {
                mode: "builtin",
                cops: { "Style/CollectionMethods" => { "PreferredMethods" => { "collect" => "each_with_object" } } }
              },
              b: { mode: "policy_only", cops: {} }
            }
          )
        ]
      )
      profile = build_profile(answers: { "prefer_map" => "a", "prefer_collect" => "a" })

      expect do
        described_class.new(catalog: catalog, profile: profile).merge
      end.to raise_error(ComprehensionCode::RubocopConfigConflictError) { |error|
        expect(error.message).to include("Style/CollectionMethods")
        expect(error.message).to include("PreferredMethods.collect")
        expect(error.message).to include("prefer_map")
        expect(error.message).to include("prefer_collect")
      }
    end

    it "raises RubocopConfigConflictError when a Hash parameter conflicts with a scalar value" do
      catalog = build_catalog(
        rules: [
          build_rule(
            rule_id: "rule_hash",
            options_map: {
              a: { mode: "builtin", cops: { "Style/Sample" => { "Config" => { "A" => 1 } } } },
              b: { mode: "policy_only", cops: {} }
            }
          ),
          build_rule(
            rule_id: "rule_scalar",
            options_map: {
              a: { mode: "builtin", cops: { "Style/Sample" => { "Config" => true } } },
              b: { mode: "policy_only", cops: {} }
            }
          )
        ]
      )
      profile = build_profile(answers: { "rule_hash" => "a", "rule_scalar" => "a" })

      expect do
        described_class.new(catalog: catalog, profile: profile).merge
      end.to raise_error(ComprehensionCode::RubocopConfigConflictError, %r{Style/Sample.*Config})
    end

    it "returns an empty hash when no rules export any cops" do
      catalog = build_catalog(
        rules: [
          build_rule(
            rule_id: "r1",
            options_map: { a: { mode: "policy_only", cops: {} }, b: { mode: "policy_only", cops: {} } }
          )
        ]
      )
      profile = build_profile(answers: { "r1" => "a" })

      expect(described_class.new(catalog: catalog, profile: profile).merge).to eq({})
    end
  end
end
