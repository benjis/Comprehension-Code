# frozen_string_literal: true

module ComprehensionCode
  class CLI < Thor
    DEFAULT_CATALOG_PATH = File.expand_path("../../data/rules/ruby_v1.yml", __dir__)
    HANDLED_ERRORS = [
      RuleCatalog::ValidationError,
      ProfileError,
      PolicyCompilationError,
      RubocopCompilationError,
      CommandError
    ].freeze

    class << self
      def exit_on_failure?
        true
      end

      def run(argv, stderr: $stderr)
        start(argv)
        0
      rescue *HANDLED_ERRORS => e
        stderr.puts("Error: #{e.message}")
        1
      end
    end

    class_option :policies_dir, type: :string, default: ProfileStore::DEFAULT_BASE_DIR,
                                desc: "Directory for profile and compiled artifacts"
    class_option :catalog, type: :string, default: DEFAULT_CATALOG_PATH,
                           desc: "Path to rule catalog YAML"

    desc "status", "Show onboarding progress and artifact paths"
    def status
      catalog, profile = load_context
      StatusCommand.new(catalog: catalog, profile: profile).call
    end

    desc "export", "Compile policy markdown and personal RuboCop config"
    option :with_examples, type: :boolean, default: false, desc: "Include Good/Bad code examples"
    option :out_dir, type: :string, desc: "Output directory (defaults to --policies-dir)"
    def export
      catalog, profile = load_context
      ExportCommand.new(
        catalog: catalog,
        profile: profile,
        out_dir: export_dir,
        with_examples: options[:with_examples]
      ).call
    end

    desc "onboard", "Run interactive rule preference questionnaire"
    option :all, type: :boolean, default: false, desc: "Prompt for all rules in the catalog"
    option :rule, type: :string, desc: "Prompt for a single specific rule ID"
    option :lang, type: :string, default: OnboardLocale::DEFAULT_LANGUAGE,
                  desc: "Onboarding prompt language (en or zh)"
    def onboard
      catalog, profile = load_context
      locale = OnboardLocale.load(lang: options[:lang], language: catalog.language, version: catalog.version)
      prompter = OnboardPrompter.new(locale: locale)
      OnboardCommand.new(
        catalog: catalog,
        profile: profile,
        all: options[:all],
        rule_id: options[:rule],
        prompter: prompter
      ).call
    end

    desc "benchmark SUBCOMMAND", "Run and inspect isolated policy compliance benchmarks"
    subcommand "benchmark", ComprehensionCode::Benchmark::CLI

    private

    def load_context
      catalog = RuleCatalog.load(options[:catalog])
      profile = ProfileStore.load(language: catalog.language, base_dir: options[:policies_dir])
      [catalog, profile]
    end

    def export_dir
      options[:out_dir].nil? ? options[:policies_dir] : options[:out_dir]
    end
  end
end
