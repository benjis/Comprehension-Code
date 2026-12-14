# frozen_string_literal: true

require "yaml"

module ComprehensionCode
  class OnboardLocale
    SUPPORTED_LANGUAGES = %w[en zh].freeze
    DEFAULT_LANGUAGE = "en"
    DEFAULT_LOCALES_DIR = File.expand_path("../../data/locales", __dir__)
    DEFAULT_UI = {
      prompt_choice: "Choose [a/b/n(no_preference)/q(quit)]: ",
      invalid_choice: "Invalid choice. Enter a, b, n, or q: ",
      all_answered: "All rules are already answered. Use --all to redo or --rule RULE_ID to update one rule.",
      progress_saved: "Progress saved. Exiting onboard session."
    }.freeze

    class << self
      def load(lang: DEFAULT_LANGUAGE, language: "ruby", version: 1, locales_dir: DEFAULT_LOCALES_DIR)
        validate_lang!(lang)
        if lang == "en"
          default
        else
          data = load_locale_data(lang: lang, language: language, version: version, locales_dir: locales_dir)
          new(lang: lang, data: data)
        end
      end

      def default
        new(lang: DEFAULT_LANGUAGE, data: {})
      end

      private

      def validate_lang!(lang)
        if !lang.is_a?(String) || !SUPPORTED_LANGUAGES.include?(lang)
          supported = SUPPORTED_LANGUAGES.join(", ")
          raise CommandError, "Unsupported language \"#{lang}\". Supported languages: #{supported}."
        end
      end

      def load_locale_data(lang:, language:, version:, locales_dir:)
        path = File.join(locales_dir, "#{language}_v#{version}_#{lang}.yml")
        raw = YAML.safe_load_file(path, aliases: false)
        validate_locale_payload!(raw: raw, path: path)
      rescue SystemCallError, Psych::Exception => e
        raise CommandError, "Failed to load locale file \"#{path}\": #{e.message}"
      end

      def validate_locale_payload!(raw:, path:)
        if raw.is_a?(Hash) && raw["ui"].is_a?(Hash)
          raw
        else
          raise CommandError, "Invalid locale file \"#{path}\": expected a YAML mapping with a 'ui' section."
        end
      end
    end

    attr_reader :lang

    def initialize(lang:, data:)
      @lang = lang
      @ui = build_ui_map(data["ui"])
      @categories = data.fetch("categories", {})
      @rules = data.fetch("rules", {})
    end

    def category_name(category)
      @categories.fetch(category.id, category.name)
    end

    def rule_title(rule)
      @rules.dig(rule.rule_id, "title") || rule.title
    end

    def option_label(rule_id:, option:)
      @rules.dig(rule_id, "options", option.key) || option.label
    end

    def ui(key)
      @ui.fetch(key)
    end

    private

    def build_ui_map(overrides)
      if overrides.is_a?(Hash)
        symbolized = overrides.transform_keys { |key| key.to_sym }
        DEFAULT_UI.merge(symbolized).freeze
      else
        DEFAULT_UI
      end
    end
  end
end
