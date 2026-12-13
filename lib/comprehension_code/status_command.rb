# frozen_string_literal: true

module ComprehensionCode
  class StatusCommand
    def initialize(catalog:, profile:, output: $stdout)
      @catalog = catalog
      @profile = profile
      @output = output
    end

    def call
      counts = summary_counts
      @output.puts(format_summary(counts))
      @output.puts("Categories:")
      category_progress_lines.each { |line| @output.puts(line) }
      @output.puts("Paths:")
      artifact_paths_lines.each { |line| @output.puts(line) }
    end

    private

    def summary_counts
      rule_ids = @catalog.rule_ids
      answered = rule_ids.count { |id| %w[a b].include?(@profile.choice_for(id)) }
      no_pref = rule_ids.count { |id| @profile.choice_for(id) == "no_preference" }
      pending = @profile.pending_rules(catalog: @catalog).length
      { total: rule_ids.length, answered: answered, no_preference: no_pref, pending: pending }
    end

    def format_summary(counts)
      "Total: #{counts[:total]} | Answered: #{counts[:answered]} | " \
        "No Preference: #{counts[:no_preference]} | Pending: #{counts[:pending]}"
    end

    def category_progress_lines
      @catalog.categories.map do |category|
        rules = @catalog.find_rules_by_category(category.id)
        done = rules.count { |rule| !@profile.choice_for(rule.rule_id).nil? }
        "  - #{category.name}: #{done}/#{rules.length}"
      end
    end

    def artifact_paths_lines
      dir = File.dirname(@profile.file_path)
      [
        "  - Profile: #{@profile.file_path}",
        "  - Policy: #{File.join(dir, "#{@catalog.language}_implementation_policy.md")}",
        "  - RuboCop: #{File.join(dir, RubocopConfigCompiler::OUTPUT_FILENAME)}"
      ]
    end
  end
end
