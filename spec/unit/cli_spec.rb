# frozen_string_literal: true

require "stringio"
require "spec_helper"

RSpec.describe ComprehensionCode::CLI do
  describe ".exit_on_failure?" do
    it "returns true so Thor exits non-zero on invalid commands or arguments" do
      expect(described_class.exit_on_failure?).to be(true)
    end
  end

  describe ".run" do
    it "catches domain errors, writes a readable message to stderr, and returns exit code 1" do
      stderr = StringIO.new
      exit_code = described_class.run(
        ["status", "--catalog", "/nonexistent/catalog.yml"],
        stderr: stderr
      )

      expect(exit_code).to eq(1)
      expect(stderr.string).to start_with("Error:")
      expect(stderr.string).not_to include(".rb:")
    end
  end
end
