# frozen_string_literal: true

require "tmpdir"
require "yaml"
require "spec_helper"

RSpec.describe ComprehensionCode::ProfileStore do
  describe ".load" do
    it "rejects non-string, blank, uppercase, hyphenated, and traversal language values" do
      Dir.mktmpdir do |dir|
        [nil, :ruby, "", "  ", "Ruby", "ruby-v1", "../ruby", "a/b", "a\\b"].each do |bad_lang|
          expect do
            described_class.load(language: bad_lang, base_dir: dir)
          end.to raise_error(ComprehensionCode::ProfileError)
        end
      end
    end

    it "accepts lowercase alphanumeric and underscore language names" do
      Dir.mktmpdir do |dir|
        store = described_class.load(language: "ruby_3_4", base_dir: dir)
        expect(store.language).to eq("ruby_3_4")
        expect(store.file_path).to eq(File.join(dir, "ruby_3_4_profile.yml"))
      end
    end

    it "rejects YAML containing aliases or unexpected types via safe_load_file" do
      Dir.mktmpdir do |dir|
        yaml_with_alias = <<~YAML
          version: 1
          language: ruby
          defaults: &def
            choice: a
          answers:
            <<: *def
        YAML
        File.write(File.join(dir, "ruby_profile.yml"), yaml_with_alias)

        expect do
          described_class.load(language: "ruby", base_dir: dir)
        end.to raise_error(ComprehensionCode::ProfileError)
      end
    end

    it "rejects non-hash answers, non-string rule_id keys, and invalid choice values" do
      Dir.mktmpdir do |dir|
        path = File.join(dir, "ruby_profile.yml")

        File.write(path, YAML.dump({ "version" => 1, "language" => "ruby", "answers" => [] }))
        expect { described_class.load(language: "ruby", base_dir: dir) }.to raise_error(ComprehensionCode::ProfileError)

        File.write(path, YAML.dump({ "version" => 1, "language" => "ruby", "answers" => { 123 => "a" } }))
        expect { described_class.load(language: "ruby", base_dir: dir) }.to raise_error(ComprehensionCode::ProfileError)

        File.write(path, YAML.dump({ "version" => 1, "language" => "ruby", "answers" => { "rule_1" => "yes" } }))
        expect { described_class.load(language: "ruby", base_dir: dir) }.to raise_error(ComprehensionCode::ProfileError)
      end
    end
  end

  describe "#record" do
    it "overwrites an existing choice in memory and rejects invalid rule_id or choice" do
      Dir.mktmpdir do |dir|
        store = described_class.load(language: "ruby", base_dir: dir)
        store.record(rule_id: "r1", choice: "a")
        store.record(rule_id: "r1", choice: "b")

        expect(store.choice_for("r1")).to eq("b")
        expect { store.record(rule_id: nil, choice: "a") }.to raise_error(ComprehensionCode::ProfileError)
        expect { store.record(rule_id: "   ", choice: "a") }.to raise_error(ComprehensionCode::ProfileError)
        expect { store.record(rule_id: :r1, choice: "a") }.to raise_error(ComprehensionCode::ProfileError)
        expect { store.record(rule_id: "r1", choice: :a) }.to raise_error(ComprehensionCode::ProfileError)
      end
    end
  end

  describe "#pending_rules" do
    it "returns an empty frozen array when all catalog rules are answered" do
      Dir.mktmpdir do |dir|
        catalog = ComprehensionCode::RuleCatalog.new(
          version: 1,
          language: "ruby",
          categories: [ComprehensionCode::Category.new(id: "cat", name: "Cat")],
          rules: [
            ComprehensionCode::Rule.new(rule_id: "r1", category: "cat", title: "T1", options: {}),
            ComprehensionCode::Rule.new(rule_id: "r2", category: "cat", title: "T2", options: {})
          ]
        )
        store = described_class.load(language: "ruby", base_dir: dir)
        store.record(rule_id: "r1", choice: "a")
        store.record(rule_id: "r2", choice: "no_preference")

        pending = store.pending_rules(catalog: catalog)
        expect(pending).to eq([])
        expect(pending).to be_frozen
      end
    end
  end

  describe "#save" do
    it "cleans up temporary files and raises ProfileError when atomic rename fails" do
      Dir.mktmpdir do |dir|
        store = described_class.load(language: "ruby", base_dir: dir)
        store.record(rule_id: "r1", choice: "a")

        allow(File).to receive(:rename).and_raise(Errno::EACCES, "denied")

        expect { store.save }.to raise_error(ComprehensionCode::ProfileError)
        expect(Dir.children(dir)).to eq([])
      end
    end
  end
end
