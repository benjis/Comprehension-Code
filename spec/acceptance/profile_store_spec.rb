# frozen_string_literal: true

require "time"
require "tmpdir"
require "yaml"
require "spec_helper"

RSpec.describe ComprehensionCode::ProfileStore do
  let(:catalog_path) { File.expand_path("../../data/rules/ruby_v1.yml", __dir__) }
  let(:ruby_catalog) { ComprehensionCode::RuleCatalog.load(catalog_path) }

  def write_profile_yaml(dir:, language:, content:)
    path = File.join(dir, "#{language}_profile.yml")
    File.write(path, content)
    path
  end

  describe "language validation and path resolution" do
    it "rejects invalid language names containing path traversal, slashes, or blank values" do
      Dir.mktmpdir do |dir|
        ["", "   ", "../etc", "ruby/v1", "ruby\\v1", "Ruby", "ruby-v1", nil, 123].each do |invalid_lang|
          expect do
            described_class.load(language: invalid_lang, base_dir: dir)
          end.to raise_error(ComprehensionCode::ProfileError)
        end
      end
    end

    it "resolves default file_path under ~/.config/comprehension-workflow/policies " \
       "and initializes missing files in memory without creating directories" do
      default_store = described_class.load(language: "ruby_test_nonexistent_default")
      expected_default = File.expand_path(
        "~/.config/comprehension-workflow/policies/ruby_test_nonexistent_default_profile.yml"
      )
      expect(default_store.file_path).to eq(expected_default)

      Dir.mktmpdir do |dir|
        nested_dir = File.join(dir, "nested", "policies")
        store = described_class.load(language: "ruby", base_dir: nested_dir)

        expect(store.language).to eq("ruby")
        expect(store.file_path).to eq(File.join(nested_dir, "ruby_profile.yml"))
        expect(store.answers).to eq({})
        expect(store.answers).to be_frozen
        expect(Dir.exist?(nested_dir)).to be(false)
        expect(File.exist?(store.file_path)).to be(false)
      end
    end
  end

  describe "loading and failing fast on corrupted profiles" do
    it "fails fast with ProfileError on corrupted YAML, unreadable files, " \
       "mismatched language, invalid version, or invalid answers" do
      Dir.mktmpdir do |dir|
        bad_yaml_path = write_profile_yaml(dir: dir, language: "ruby", content: "version: [unclosed")
        expect { described_class.load(language: "ruby", base_dir: dir) }.to raise_error(ComprehensionCode::ProfileError)
        expect(File.read(bad_yaml_path)).to eq("version: [unclosed")

        write_profile_yaml(dir: dir, language: "ruby", content: YAML.dump(%w[not a hash]))
        expect { described_class.load(language: "ruby", base_dir: dir) }.to raise_error(ComprehensionCode::ProfileError)

        write_profile_yaml(
          dir: dir, language: "ruby", content: YAML.dump({ "version" => 2, "language" => "ruby", "answers" => {} })
        )
        expect { described_class.load(language: "ruby", base_dir: dir) }.to raise_error(ComprehensionCode::ProfileError)

        write_profile_yaml(
          dir: dir, language: "ruby", content: YAML.dump({ "version" => 1, "language" => "python", "answers" => {} })
        )
        expect { described_class.load(language: "ruby", base_dir: dir) }.to raise_error(ComprehensionCode::ProfileError)

        write_profile_yaml(
          dir: dir,
          language: "ruby",
          content: YAML.dump({ "version" => 1, "language" => "ruby", "answers" => { "r1" => "invalid_choice" } })
        )
        expect { described_class.load(language: "ruby", base_dir: dir) }.to raise_error(ComprehensionCode::ProfileError)

        write_profile_yaml(
          dir: dir,
          language: "ruby",
          content: YAML.dump({ "version" => 1, "language" => "ruby", "answers" => { "" => "a" } })
        )
        expect { described_class.load(language: "ruby", base_dir: dir) }.to raise_error(ComprehensionCode::ProfileError)

        unreadable_path = write_profile_yaml(
          dir: dir, language: "ruby", content: YAML.dump({ "version" => 1, "language" => "ruby", "answers" => {} })
        )
        File.chmod(0o000, unreadable_path)
        begin
          expect { described_class.load(language: "ruby", base_dir: dir) }.to raise_error(ComprehensionCode::ProfileError)
        ensure
          File.chmod(0o644, unreadable_path)
        end
      end
    end

    it "tolerates missing updated_at when loading manually edited profiles, " \
       "but rejects blank or non-string updated_at" do
      Dir.mktmpdir do |dir|
        write_profile_yaml(
          dir: dir,
          language: "ruby",
          content: YAML.dump(
            { "version" => 1, "language" => "ruby", "answers" => { "mutually_exclusive_branches" => "a" } }
          )
        )
        store = described_class.load(language: "ruby", base_dir: dir)
        expect(store.choice_for("mutually_exclusive_branches")).to eq("a")

        write_profile_yaml(
          dir: dir,
          language: "ruby",
          content: YAML.dump({ "version" => 1, "language" => "ruby", "updated_at" => "   ", "answers" => {} })
        )
        expect { described_class.load(language: "ruby", base_dir: dir) }.to raise_error(ComprehensionCode::ProfileError)
      end
    end
  end

  describe "recording answers, querying, incremental diff, and atomic save" do
    it "records valid choices in memory without auto-saving and rejects invalid choice or rule_id" do
      Dir.mktmpdir do |dir|
        store = described_class.load(language: "ruby", base_dir: dir)

        store.record(rule_id: "mutually_exclusive_branches", choice: "a")
        store.record(rule_id: "unless_keyword", choice: "no_preference")

        expect(store.choice_for("mutually_exclusive_branches")).to eq("a")
        expect(store.choice_for("unless_keyword")).to eq("no_preference")
        expect(store.choice_for("unknown_rule")).to be_nil
        expect(store.answers).to eq(
          "mutually_exclusive_branches" => "a",
          "unless_keyword" => "no_preference"
        )
        expect(store.answers).to be_frozen
        expect(File.exist?(store.file_path)).to be(false)

        expect { store.record(rule_id: "unless_keyword", choice: "c") }.to raise_error(ComprehensionCode::ProfileError)
        expect { store.record(rule_id: "", choice: "a") }.to raise_error(ComprehensionCode::ProfileError)
      end
    end

    it "computes pending_rules in catalog order, rejects mismatched catalog language, and preserves orphaned answers" do
      Dir.mktmpdir do |dir|
        write_profile_yaml(
          dir: dir,
          language: "ruby",
          content: YAML.dump(
            {
              "version" => 1,
              "language" => "ruby",
              "answers" => {
                "mutually_exclusive_branches" => "a",
                "removed_legacy_rule" => "b"
              }
            }
          )
        )

        store = described_class.load(language: "ruby", base_dir: dir)
        expect(store.choice_for("removed_legacy_rule")).to eq("b")

        pending = store.pending_rules(catalog: ruby_catalog)
        expect(pending).to be_frozen
        expect(pending.size).to eq(ruby_catalog.rules.size - 1)
        expect(pending.map { |rule| rule.rule_id }).not_to include("mutually_exclusive_branches")
        expect(pending.first.rule_id).to eq(ruby_catalog.rules[1].rule_id)

        python_catalog = ComprehensionCode::RuleCatalog.new(
          version: 1,
          language: "python",
          categories: ruby_catalog.categories,
          rules: ruby_catalog.rules
        )
        expect { store.pending_rules(catalog: python_catalog) }.to raise_error(ComprehensionCode::ProfileError)
      end
    end

    it "creates parent directories and atomically persists YAML with ISO 8601 updated_at on #save" do
      Dir.mktmpdir do |dir|
        nested_dir = File.join(dir, "config", "policies")
        store = described_class.load(language: "ruby", base_dir: nested_dir)
        store.record(rule_id: "mutually_exclusive_branches", choice: "b")
        store.record(rule_id: "unless_keyword", choice: "no_preference")
        store.save

        expect(File.exist?(store.file_path)).to be(true)
        saved_yaml = YAML.safe_load_file(store.file_path)
        expect(saved_yaml["version"]).to eq(1)
        expect(saved_yaml["language"]).to eq("ruby")
        expect { Time.iso8601(saved_yaml["updated_at"]) }.not_to raise_error
        expect(saved_yaml["answers"]).to eq(
          "mutually_exclusive_branches" => "b",
          "unless_keyword" => "no_preference"
        )

        reloaded = described_class.load(language: "ruby", base_dir: nested_dir)
        expect(reloaded.answers).to eq(store.answers)
        expect(Dir.children(nested_dir)).to eq(["ruby_profile.yml"])
      end
    end
  end
end
