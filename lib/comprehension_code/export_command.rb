# frozen_string_literal: true

module ComprehensionCode
  class ExportCommand
    def initialize(catalog:, profile:, out_dir: nil, with_examples: false, output: $stdout)
      @catalog = catalog
      @profile = profile
      @out_dir = out_dir
      @with_examples = with_examples
      @output = output
    end

    def call
      dir = target_dir
      policy_path = PolicyMarkdownCompiler.compile(
        catalog: @catalog, profile: @profile, base_dir: dir, with_examples: @with_examples
      )
      rubocop_path = RubocopConfigCompiler.compile(catalog: @catalog, profile: @profile, base_dir: dir)
      print_integration_hints(policy_path: policy_path, rubocop_path: rubocop_path)
      { policy_path: policy_path, rubocop_path: rubocop_path }
    end

    private

    def target_dir
      @out_dir.nil? ? File.dirname(@profile.file_path) : @out_dir
    end

    def print_integration_hints(policy_path:, rubocop_path:)
      @output.puts("Exported artifacts:")
      @output.puts("  - Policy: #{policy_path}")
      @output.puts("  - RuboCop: #{rubocop_path}")
      @output.puts("Integration hints:")
      @output.puts("  - AGENTS.md: reference #{policy_path}")
      @output.puts("  - .rubocop.yml:\n    inherit_from:\n      - #{rubocop_path}")
    end
  end
end
