# frozen_string_literal: true

module ComprehensionCode
  module Benchmark
    module PrismChecks
      module ControlFlowChecks
        class << self
          def checks
            branch_checks.merge(expression_checks)
          end

          private

          def branch_checks
            {
              %w[guard_clauses_vs_nested_conditionals b] => method(:no_early_return_guard),
              %w[modifier_conditionals_vs_block_conditionals b] => method(:block_conditionals_only),
              %w[unless_keyword a] => method(:no_unless_node),
              %w[unless_keyword b] => method(:require_unless_node),
              %w[no_double_negative a] => method(:no_double_negative),
              %w[no_double_negative b] => method(:require_double_negative),
              %w[negated_if_else_order b] => method(:negated_if_else),
              %w[compound_condition_extraction a] => method(:extracted_condition)
            }
          end

          def expression_checks
            {
              %w[compound_condition_extraction b] => method(:inline_compound_condition),
              %w[implicit_vs_explicit_return b] => method(:explicit_final_return),
              %w[ternary_vs_if_else_expression a] => method(:require_ternary),
              %w[ternary_vs_if_else_expression b] => method(:block_if_no_ternary),
              %w[conditional_assignment_vs_branch_assignment b] => method(:branch_assignment),
              %w[case_dispatch_vs_if_elsif_comparisons a] => method(:require_case_node),
              %w[case_dispatch_vs_if_elsif_comparisons b] => method(:if_without_case),
              %w[symbolic_vs_english_boolean_operators b] => method(:english_boolean_op)
            }
          end

          def no_early_return_guard(res)
            ok = AstHelpers.find_all(res, Prism::ReturnNode).empty? && !AstHelpers.find_all(res, Prism::IfNode).empty?
            AstHelpers.grade(ok, "Expected nested IfNode without early ReturnNode guard")
          end

          def block_conditionals_only(res)
            nodes = AstHelpers.find_all(res, Prism::IfNode) + AstHelpers.find_all(res, Prism::UnlessNode)
            AstHelpers.grade(!nodes.empty? && nodes.all? { |n| !n.end_keyword_loc.nil? }, "Expected block conditionals")
          end

          def no_unless_node(res)
            AstHelpers.grade(AstHelpers.find_all(res, Prism::UnlessNode).empty?, "No UnlessNode")
          end

          def require_unless_node(res)
            AstHelpers.grade(!AstHelpers.find_all(res, Prism::UnlessNode).empty?,
                             "Vacuous pass rejected: expected UnlessNode")
          end

          def no_double_negative(res) = AstHelpers.grade(!double_negative_present?(res), "No double negative")
          def require_double_negative(res) = AstHelpers.grade(double_negative_present?(res), "Expected double negative")

          def double_negative_present?(res)
            u_e = AstHelpers.find_all(res, Prism::UnlessNode).any? { |n| AstHelpers.call_names(n.predicate).include?(:empty?) }
            n_e = AstHelpers.find_all(res, Prism::CallNode).any? { |c| c.name == :! && AstHelpers.call_names(c.receiver).include?(:empty?) }
            u_e || n_e
          end

          def negated_if_else(res)
            n_if = AstHelpers.find_all(res, Prism::IfNode).any? { |n| !n.subsequent.nil? && n.predicate.is_a?(Prism::CallNode) && n.predicate.name == :! }
            u_el = AstHelpers.find_all(res, Prism::UnlessNode).any? { |n| !n.else_clause.nil? }
            AstHelpers.grade(n_if || u_el, "Expected negated if/else or unless/else")
          end

          def extracted_condition(res)
            nodes = AstHelpers.find_all(res, Prism::IfNode) + AstHelpers.find_all(res, Prism::UnlessNode)
            ok = !nodes.empty? && nodes.all? do |n|
              n.predicate.is_a?(Prism::LocalVariableReadNode) || n.predicate.is_a?(Prism::CallNode)
            end
            AstHelpers.grade(ok, "Expected extracted IfNode or UnlessNode predicate")
          end

          def inline_compound_condition(res)
            ok = AstHelpers.find_all(res, Prism::IfNode).any? { |n| n.predicate.is_a?(Prism::AndNode) }
            AstHelpers.grade(ok, "Expected inline AndNode in IfNode")
          end

          def explicit_final_return(res)
            ok = AstHelpers.find_all(res, Prism::DefNode).any? { |d| d.body&.body&.last.is_a?(Prism::ReturnNode) }
            AstHelpers.grade(ok, "Expected final statement to be ReturnNode")
          end

          def require_ternary(res)
            ok = AstHelpers.find_all(res, Prism::IfNode).any? { |n| n.if_keyword_loc.nil? }
            AstHelpers.grade(ok, "Vacuous pass rejected: expected a ternary IfNode (?:)")
          end

          def block_if_no_ternary(res)
            ifs = AstHelpers.find_all(res, Prism::IfNode)
            ok = ifs.none? { |n| n.if_keyword_loc.nil? } && ifs.any? { |n| !n.end_keyword_loc.nil? }
            AstHelpers.grade(ok, "Expected block if/else/end without ternary")
          end

          def branch_assignment(res)
            wraps = AstHelpers.find_all(res, Prism::LocalVariableWriteNode).any? { |w| w.value.is_a?(Prism::IfNode) }
            in_if = AstHelpers.find_all(res, Prism::IfNode).any? { |n| AstHelpers.find_all(n, Prism::LocalVariableWriteNode).size >= 2 }
            AstHelpers.grade(!wraps && in_if, "Expected assignment inside each IfNode branch")
          end

          def require_case_node(res)
            AstHelpers.grade(!AstHelpers.find_all(res, Prism::CaseNode).empty?,
                             "Vacuous pass rejected: expected CaseNode")
          end

          def if_without_case(res)
            ok = AstHelpers.find_all(res, Prism::CaseNode).empty? && !AstHelpers.find_all(res, Prism::IfNode).empty?
            AstHelpers.grade(ok, "Expected IfNode without CaseNode")
          end

          def english_boolean_op(res)
            ops = AstHelpers.find_all(res, Prism::OrNode) + AstHelpers.find_all(res, Prism::AndNode)
            AstHelpers.grade(ops.any? { |n| %w[or and].include?(n.operator) }, "Expected or/and keyword")
          end
        end
      end
    end
  end
end
