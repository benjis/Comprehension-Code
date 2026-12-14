# frozen_string_literal: true

module ComprehensionCode
  class CommandError < StandardError; end

  class OnboardCommand
    def initialize(catalog:, profile:, all: false, rule_id: nil, prompter: OnboardPrompter.new)
      @catalog = catalog
      @profile = profile
      @all = all
      @rule_id = rule_id
      @prompter = prompter
    end

    def call
      validate_mode!
      rules = select_target_rules
      if rules.any?
        export_artifacts if complete_session?(rules)
      else
        @prompter.info(@prompter.locale.ui(:all_answered))
      end
    end

    private

    def validate_mode!
      if @all && !@rule_id.nil?
        raise CommandError, "Cannot combine --all and --rule options."
      elsif !@rule_id.nil?
        validate_rule_id!
      end
    end

    def validate_rule_id!
      rule = @catalog.find_rule(@rule_id)
      raise CommandError, "Unknown rule_id \"#{@rule_id}\" in #{@catalog.language} catalog." if rule.nil?
    end

    def select_target_rules
      if @all
        @catalog.rules
      elsif !@rule_id.nil?
        [@catalog.find_rule(@rule_id)]
      else
        @profile.pending_rules(catalog: @catalog)
      end
    end

    def complete_session?(rules)
      rules.each_with_index do |rule, index|
        choice = prompt_rule(rule: rule, index: index + 1, total: rules.length)
        if choice == :quit
          @prompter.info(@prompter.locale.ui(:progress_saved))
          return false
        end
        save_choice(rule_id: rule.rule_id, choice: choice)
      end
      true
    end

    def prompt_rule(rule:, index:, total:)
      category = @catalog.find_category(rule.category)
      category_name = category.nil? ? nil : @prompter.locale.category_name(category)
      @prompter.prompt(rule: rule, index: index, total: total, category_name: category_name)
    end

    def save_choice(rule_id:, choice:)
      @profile.record(rule_id: rule_id, choice: choice)
      @profile.save
    end

    def export_artifacts
      ExportCommand.new(catalog: @catalog, profile: @profile, output: @prompter.output).call
    end
  end
end
