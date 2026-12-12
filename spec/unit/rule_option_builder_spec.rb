# frozen_string_literal: true

require "spec_helper"

RSpec.describe ComprehensionCode::RuleOptionBuilder do
  let(:error_class) { Class.new(StandardError) }
  let(:builder) { described_class.new(error_class: error_class) }
  let(:rule_context) { "rule 'r1' (rules[0])" }

  def valid_option(mode: "policy_only", cops: {})
    {
      "label" => "Option Label",
      "policy" => "Option Policy",
      "code" => "puts :ok",
      "rubocop" => { "mode" => mode, "cops" => cops }
    }
  end

  def valid_options
    {
      "a" => valid_option(mode: "partial", cops: { "Style/GuardClause" => { "Enabled" => false } }),
      "b" => valid_option(mode: "policy_only", cops: {})
    }
  end

  describe "#validate_all" do
    it "accepts valid options with builtin, partial, and policy_only modes" do
      options = {
        "a" => valid_option(mode: "builtin", cops: { "Style/GuardClause" => { "Enabled" => true } }),
        "b" => valid_option(mode: "policy_only", cops: {})
      }

      expect { builder.validate_all(raw_options: options, rule_context: rule_context) }.not_to raise_error
    end

    it "raises error_class when raw_options is not a Hash" do
      expect { builder.validate_all(raw_options: nil, rule_context: rule_context) }
        .to raise_error(error_class, /rules\[0\]\)\.options must be a Hash/)
    end

    it "raises error_class when option keys are not exactly a and b" do
      missing_b = { "a" => valid_option }
      expect { builder.validate_all(raw_options: missing_b, rule_context: rule_context) }
        .to raise_error(error_class, /options must contain exactly keys a, b/)

      extra_c = valid_options.merge("c" => valid_option)
      expect { builder.validate_all(raw_options: extra_c, rule_context: rule_context) }
        .to raise_error(error_class, /options must contain exactly keys a, b/)
    end

    it "raises error_class when an option entry is not a Hash" do
      options = valid_options.merge("a" => "invalid")

      expect { builder.validate_all(raw_options: options, rule_context: rule_context) }
        .to raise_error(error_class, /option 'a' must be a Hash/)
    end

    it "raises error_class when label, policy, or code is blank or missing" do
      %w[label policy code].each do |field|
        options = valid_options
        options["b"][field] = "  "

        expect { builder.validate_all(raw_options: options, rule_context: rule_context) }
          .to raise_error(error_class, /option 'b'\.#{field} must be a non-empty String/)
      end
    end

    it "raises error_class when rubocop is not a Hash or mode is invalid" do
      non_hash_rubocop = valid_options
      non_hash_rubocop["a"]["rubocop"] = []
      expect { builder.validate_all(raw_options: non_hash_rubocop, rule_context: rule_context) }
        .to raise_error(error_class, /option 'a'\.rubocop must be a Hash/)

      bad_mode = valid_options
      bad_mode["a"]["rubocop"]["mode"] = "custom"
      expect { builder.validate_all(raw_options: bad_mode, rule_context: rule_context) }
        .to raise_error(error_class, /option 'a'\.rubocop\.mode must be one of builtin, partial, policy_only/)
    end

    it "raises error_class when cops is not a Hash" do
      options = valid_options
      options["a"]["rubocop"]["cops"] = []

      expect { builder.validate_all(raw_options: options, rule_context: rule_context) }
        .to raise_error(error_class, /option 'a'\.rubocop\.cops must be a Hash/)
    end

    it "raises error_class when policy_only has non-empty cops" do
      options = valid_options
      options["b"]["rubocop"]["cops"] = { "Style/GuardClause" => { "Enabled" => true } }

      expect { builder.validate_all(raw_options: options, rule_context: rule_context) }
        .to raise_error(error_class, /must be an empty Hash when mode is 'policy_only'/)
    end

    it "raises error_class when builtin or partial has empty cops" do
      %w[builtin partial].each do |mode|
        options = valid_options
        options["a"]["rubocop"] = { "mode" => mode, "cops" => {} }

        expect { builder.validate_all(raw_options: options, rule_context: rule_context) }
          .to raise_error(error_class, /must be a non-empty Hash when mode is '#{mode}'/)
      end
    end

    it "raises error_class when cop_name is blank or non-String" do
      [nil, "", "   ", 123].each do |bad_cop|
        options = valid_options
        options["a"]["rubocop"]["cops"] = { bad_cop => { "Enabled" => true } }

        expect { builder.validate_all(raw_options: options, rule_context: rule_context) }
          .to raise_error(error_class, /rubocop\.cops cop name must be a non-empty String/)
      end
    end

    it "raises error_class when cop_config is not a Hash" do
      [nil, true, [], "enabled"].each do |bad_config|
        options = valid_options
        options["a"]["rubocop"]["cops"] = { "Style/GuardClause" => bad_config }

        expect { builder.validate_all(raw_options: options, rule_context: rule_context) }
          .to raise_error(error_class, %r{rubocop\.cops\['Style/GuardClause'\] must be a Hash})
      end
    end
  end

  describe "#build_all" do
    it "builds a frozen Hash of RuleOption objects with deeply frozen RubocopConfig cops" do
      options = valid_options
      options["a"]["rubocop"]["cops"]["Style/GuardClause"]["Exclude"] = ["spec/**/*"]

      built = builder.build_all(raw_options: options)

      expect(built).to be_frozen
      expect(built.keys).to eq(%w[a b])
      expect(built["a"]).to be_a(ComprehensionCode::RuleOption)
      expect(built["a"].key).to eq("a")
      expect(built["a"].key).to be_frozen
      expect(built["a"].label).to be_frozen
      expect(built["a"].policy).to be_frozen
      expect(built["a"].code).to be_frozen
      expect(built["a"].rubocop).to be_a(ComprehensionCode::RubocopConfig)
      expect(built["a"].rubocop.cops).to be_frozen
      expect(built["a"].rubocop.cops["Style/GuardClause"]).to be_frozen
      expect(built["a"].rubocop.cops["Style/GuardClause"]["Exclude"]).to be_frozen
      expect(built["a"].rubocop.cops["Style/GuardClause"]["Exclude"][0]).to be_frozen
    end
  end
end
