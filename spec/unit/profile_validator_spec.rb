# frozen_string_literal: true

require "spec_helper"

RSpec.describe ComprehensionCode::ProfileValidator do
  describe ".validate_language!" do
    it "accepts lowercase alphanumeric and underscore strings and rejects others" do
      expect(described_class.validate_language!("ruby_3_4")).to be_nil
      expect { described_class.validate_language!("../etc") }.to raise_error(ComprehensionCode::ProfileError)
      expect { described_class.validate_language!("Ruby") }.to raise_error(ComprehensionCode::ProfileError)
    end
  end

  describe ".validate_profile_data!" do
    it "validates version, language, optional updated_at, and answers" do
      valid = { "version" => 1, "language" => "ruby", "answers" => { "r1" => "a" } }
      expect { described_class.validate_profile_data!(data: valid, expected_language: "ruby") }.not_to raise_error

      bad_version = { "version" => 99, "language" => "ruby", "answers" => {} }
      expect do
        described_class.validate_profile_data!(data: bad_version, expected_language: "ruby")
      end.to raise_error(ComprehensionCode::ProfileError)

      bad_updated_at = { "version" => 1, "language" => "ruby", "updated_at" => "  ", "answers" => {} }
      expect do
        described_class.validate_profile_data!(data: bad_updated_at, expected_language: "ruby")
      end.to raise_error(ComprehensionCode::ProfileError)
    end
  end

  describe ".validate_rule_id! and .validate_choice!" do
    it "accepts valid rule_id and choices and rejects invalid values" do
      expect(described_class.validate_rule_id!("unless_keyword")).to be_nil
      expect(described_class.validate_choice!("no_preference")).to be_nil
      expect { described_class.validate_rule_id!(" ") }.to raise_error(ComprehensionCode::ProfileError)
      expect { described_class.validate_choice!("c") }.to raise_error(ComprehensionCode::ProfileError)
    end
  end
end
