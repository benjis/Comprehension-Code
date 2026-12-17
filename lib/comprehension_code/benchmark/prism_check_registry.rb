# frozen_string_literal: true

require "prism"

module ComprehensionCode
  module Benchmark
    class PrismCheckRegistry
      CHECK_MODULES = [
        PrismChecks::ControlFlowChecks,
        PrismChecks::FunctionalChecks,
        PrismChecks::DataModelingChecks,
        PrismChecks::ErrorHandlingChecks,
        PrismChecks::ScopeModularityChecks
      ].freeze

      def initialize
        @checks = build_checks
      end

      def registered?(rule_id, option)
        @checks.key?([rule_id.to_s, option.to_s])
      end

      def evaluate(rule_id:, option:, parse_result:)
        key = [rule_id.to_s, option.to_s]
        check = @checks[key]
        raise CommandError, "No Prism check registered for #{rule_id} (option #{option})" if check.nil?

        check.call(parse_result)
      end

      private

      def build_checks
        CHECK_MODULES.each_with_object({}) { |mod, acc| acc.merge!(mod.checks) }
      end
    end
  end
end
