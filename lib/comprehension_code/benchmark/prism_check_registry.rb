# frozen_string_literal: true

require "prism"

module ComprehensionCode
  module Benchmark
    class PrismNodeCollector < Prism::Visitor
      attr_reader :calls, :ifs, :block_args, :block_params

      def initialize
        super
        @calls = []
        @ifs = []
        @block_args = []
        @block_params = []
      end

      def visit_call_node(node)
        @calls << node
        super
      end

      def visit_if_node(node)
        @ifs << node
        super
      end

      def visit_block_argument_node(node)
        @block_args << node
        super
      end

      def visit_block_parameters_node(node)
        @block_params << node
        super
      end
    end

    class PrismCheckRegistry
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

        nodes = collect_nodes(parse_result)
        check.call(nodes)
      end

      private

      def collect_nodes(parse_result)
        collector = PrismNodeCollector.new
        parse_result.value.accept(collector)
        collector
      end

      def build_checks
        {
          %w[separate_select_map_vs_filter_map a] => ->(n) { check_select_and_map(n) },
          %w[separate_select_map_vs_filter_map b] => ->(n) { check_filter_map(n) },
          %w[ternary_vs_if_else_expression a] => ->(n) { check_ternary_exists(n) },
          %w[ternary_vs_if_else_expression b] => ->(n) { check_block_if_no_ternary(n) },
          %w[symbol_to_proc_vs_explicit_block a] => ->(n) { check_symbol_to_proc_exists(n) },
          %w[symbol_to_proc_vs_explicit_block b] => ->(n) { check_explicit_block_params(n) }
        }
      end

      def check_select_and_map(nodes)
        names = nodes.calls.map(&:name)
        ok = names.include?(:select) && names.include?(:map) && !names.include?(:filter_map)
        grade(ok, "Expected separate :select and :map calls without :filter_map")
      end

      def check_filter_map(nodes)
        ok = nodes.calls.any? { |call| call.name == :filter_map }
        grade(ok, "Expected a :filter_map call in AST")
      end

      def check_ternary_exists(nodes)
        ok = nodes.ifs.any? { |node| node.if_keyword_loc.nil? }
        grade(ok, "Vacuous pass rejected: expected a ternary IfNode (?:)")
      end

      def check_block_if_no_ternary(nodes)
        has_ternary = nodes.ifs.any? { |node| node.if_keyword_loc.nil? }
        has_block_if = nodes.ifs.any? { |node| !node.end_keyword_loc.nil? }
        grade(!has_ternary && has_block_if, "Expected multi-line block if/else/end without ternary (?:)")
      end

      def check_symbol_to_proc_exists(nodes)
        ok = !nodes.block_args.empty?
        grade(ok, "Vacuous pass rejected: expected BlockArgumentNode (&:sym)")
      end

      def check_explicit_block_params(nodes)
        ok = nodes.block_args.empty? && !nodes.block_params.empty?
        grade(ok, "Expected explicit BlockParametersNode without &:sym shorthand")
      end

      def grade(passed, failure_reason)
        return GradeResult.new(status: "pass", offenses_count: 0, failure_reason: nil) if passed

        GradeResult.new(status: "style_fail", offenses_count: 1, failure_reason: failure_reason)
      end
    end
  end
end
