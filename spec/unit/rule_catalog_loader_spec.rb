# frozen_string_literal: true

require "spec_helper"

RSpec.describe ComprehensionCode::RuleCatalogLoader do
  let(:error_class) { Class.new(StandardError) }
  let(:catalog_path) { "/memory/catalog.yml" }

  def valid_option(label:, mode:, cops:)
    {
      "label" => label,
      "policy" => "Policy #{label}",
      "code" => "code_#{label.downcase}",
      "rubocop" => { "mode" => mode, "cops" => cops }
    }
  end

  def valid_rule
    {
      "rule_id" => "r1",
      "category" => "branching",
      "title" => "Rule 1",
      "options" => {
        "a" => valid_option(label: "A", mode: "policy_only", cops: {}),
        "b" => valid_option(label: "B", mode: "builtin", cops: { "Style/GuardClause" => { "Enabled" => true } })
      }
    }
  end

  def valid_payload
    {
      "version" => 1,
      "language" => "ruby",
      "categories" => [{ "id" => "branching", "name" => "Branching" }, { "id" => "clarity", "name" => "Clarity" }],
      "rules" => [valid_rule]
    }
  end

  def stub_yaml(payload)
    allow(File).to receive(:file?).with(catalog_path).and_return(true)
    allow(YAML).to receive(:safe_load_file)
      .with(catalog_path, permitted_classes: [], aliases: false)
      .and_return(payload)
  end

  def load_path(path)
    described_class.new(path: path, error_class: error_class).load
  end

  describe "#load" do
    it "loads a valid payload into a frozen RuleCatalog" do
      stub_yaml(valid_payload)

      catalog = load_path(catalog_path)

      expect(catalog).to be_a(ComprehensionCode::RuleCatalog)
      expect(catalog.version).to eq(1)
      expect(catalog.language).to eq("ruby")
      expect(catalog.categories.map { |cat| cat.id }).to eq(%w[branching clarity])
      expect(catalog.categories).to be_frozen
      expect(catalog.rule_ids).to eq(["r1"])
    end

    it "raises error_class when path is nil, non-String, or blank" do
      expect { load_path(nil) }.to raise_error(error_class, /catalog path must be a non-empty String/)
      expect { load_path(123) }.to raise_error(error_class, /catalog path must be a non-empty String/)
      expect { load_path("   ") }.to raise_error(error_class, /catalog path must be a non-empty String/)
    end

    it "raises error_class when file does not exist" do
      allow(File).to receive(:file?).with(catalog_path).and_return(false)

      expect { load_path(catalog_path) }
        .to raise_error(error_class, %r{catalog file not found at '/memory/catalog\.yml'})
    end

    it "raises error_class when YAML parsing raises Psych::Exception" do
      allow(File).to receive(:file?).with(catalog_path).and_return(true)
      allow(YAML).to receive(:safe_load_file)
        .and_raise(Psych::SyntaxError.new(catalog_path, 1, 1, 0, "unexpected token", nil))

      expect { load_path(catalog_path) }.to raise_error(error_class, /invalid YAML/)
    end

    it "raises error_class when reading file raises SystemCallError" do
      allow(File).to receive(:file?).with(catalog_path).and_return(true)
      allow(YAML).to receive(:safe_load_file).and_raise(Errno::EACCES, catalog_path)

      expect { load_path(catalog_path) }.to raise_error(error_class, /unable to read catalog file/)
    end

    it "raises error_class when top-level YAML node is not a Hash" do
      stub_yaml(["not_a_hash"])
      expect { load_path(catalog_path) }.to raise_error(error_class, /top-level YAML node.*must be a Hash/)

      stub_yaml(nil)
      expect { load_path(catalog_path) }.to raise_error(error_class, /top-level YAML node.*must be a Hash/)
    end

    it "raises error_class when version is missing, non-Integer, zero, or negative" do
      [nil, "1", 1.5, 0, -2].each do |bad_version|
        payload = valid_payload
        payload["version"] = bad_version
        stub_yaml(payload)

        expect { load_path(catalog_path) }
          .to raise_error(error_class, /top-level 'version' must be a positive Integer/)
      end
    end

    it "raises error_class when language is missing, non-String, or blank" do
      [nil, 42, "", "  \t "].each do |bad_language|
        payload = valid_payload
        payload["language"] = bad_language
        stub_yaml(payload)

        expect { load_path(catalog_path) }
          .to raise_error(error_class, /top-level 'language' must be a non-empty String/)
      end
    end

    it "raises error_class when categories is missing, non-Array, or empty" do
      [nil, {}, []].each do |bad_categories|
        payload = valid_payload
        payload["categories"] = bad_categories
        stub_yaml(payload)

        expect { load_path(catalog_path) }
          .to raise_error(error_class, /top-level 'categories' must be a non-empty Array/)
      end
    end

    it "raises error_class when a category entry is not a Hash" do
      payload = valid_payload
      payload["categories"] = ["branching"]
      stub_yaml(payload)

      expect { load_path(catalog_path) }.to raise_error(error_class, /categories\[0\] must be a Hash/)
    end

    it "raises error_class when a category has blank id, duplicate id, or blank name" do
      blank_id = valid_payload
      blank_id["categories"][0]["id"] = " "
      stub_yaml(blank_id)
      expect { load_path(catalog_path) }.to raise_error(error_class, /categories\[0\]\.id must be a non-empty String/)

      dup_id = valid_payload
      dup_id["categories"][1]["id"] = "branching"
      stub_yaml(dup_id)
      expect { load_path(catalog_path) }
        .to raise_error(error_class, /duplicate identifier 'branching' at categories\[1\]\.id/)

      blank_name = valid_payload
      blank_name["categories"][1]["name"] = ""
      stub_yaml(blank_name)
      expect { load_path(catalog_path) }.to raise_error(error_class, /categories\[1\]\.name must be a non-empty String/)
    end
  end
end
