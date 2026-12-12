# frozen_string_literal: true

require "spec_helper"

RSpec.describe ComprehensionCode::SchemaValidator do
  let(:error_class) { Class.new(StandardError) }
  let(:validator) { Object.new.extend(described_class) }

  describe "#validate_non_blank_string" do
    it "returns the string when non-empty and non-blank" do
      expect(validator.validate_non_blank_string(value: "ruby", context: "field", error_class: error_class))
        .to eq("ruby")
    end

    it "raises error_class for nil, non-String, empty, or whitespace-only strings" do
      [nil, 123, :sym, "", "   \n\t "].each do |bad_value|
        expect do
          validator.validate_non_blank_string(value: bad_value, context: "field", error_class: error_class)
        end.to raise_error(error_class, "field must be a non-empty String")
      end
    end
  end

  describe "#validate_non_empty_array" do
    it "returns the array when non-empty" do
      expect(validator.validate_non_empty_array(value: [1], context: "items", error_class: error_class)).to eq([1])
    end

    it "raises error_class for nil, non-Array, or empty array" do
      [nil, {}, "str", []].each do |bad_value|
        expect do
          validator.validate_non_empty_array(value: bad_value, context: "items", error_class: error_class)
        end.to raise_error(error_class, "items must be a non-empty Array")
      end
    end
  end

  describe "#validate_hash" do
    it "returns the hash for empty or populated Hash" do
      expect(validator.validate_hash(value: {}, context: "obj", error_class: error_class)).to eq({})
      expect(validator.validate_hash(value: { "a" => 1 }, context: "obj", error_class: error_class)).to eq({ "a" => 1 })
    end

    it "raises error_class for non-Hash values" do
      [nil, [], "str", 1].each do |bad_value|
        expect do
          validator.validate_hash(value: bad_value, context: "obj", error_class: error_class)
        end.to raise_error(error_class, "obj must be a Hash")
      end
    end
  end

  describe "#validate_unique_id" do
    it "returns id when not present in seen_ids" do
      expect(validator.validate_unique_id(id: "r2", seen_ids: ["r1"], context: "rules[1].id",
                                          error_class: error_class)).to eq("r2")
    end

    it "raises error_class when id is already in seen_ids" do
      expect do
        validator.validate_unique_id(id: "r1", seen_ids: ["r1"], context: "rules[1].id", error_class: error_class)
      end.to raise_error(error_class, "duplicate identifier 'r1' at rules[1].id")
    end
  end

  describe "#freeze_nested" do
    it "recursively freezes nested Hashes, Arrays, and String leaves without mutating inputs" do
      mutable_str = +"leaf"
      input = {
        "nested" => {
          "list" => [mutable_str, { "inner" => +"value" }]
        }
      }

      frozen = validator.freeze_nested(input)

      expect(frozen).to be_frozen
      expect(frozen["nested"]).to be_frozen
      expect(frozen["nested"]["list"]).to be_frozen
      expect(frozen["nested"]["list"][0]).to be_frozen
      expect(frozen["nested"]["list"][1]).to be_frozen
      expect(frozen["nested"]["list"][1]["inner"]).to be_frozen
      expect(mutable_str).not_to be_frozen
      expect(input).not_to be_frozen
    end

    it "handles immutable primitives inside nested structures" do
      frozen = validator.freeze_nested([1, true, false, nil, :sym])

      expect(frozen).to eq([1, true, false, nil, :sym])
      expect(frozen).to be_frozen
    end
  end
end
