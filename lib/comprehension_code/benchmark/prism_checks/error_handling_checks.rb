# frozen_string_literal: true

module ComprehensionCode
  module Benchmark
    module PrismChecks
      module ErrorHandlingChecks
        class << self
          def checks
            {
              %w[double_negation_vs_explicit_boolean_check a] => method(:require_double_bang),
              %w[safe_navigation_chains_vs_explicit_nil_checks a] => method(:require_safe_nav_chain),
              %w[safe_navigation_chains_vs_explicit_nil_checks b] => method(:explicit_nil_guard),
              %w[hash_fetch_vs_bracket_access a] => method(:fetch_without_brackets),
              %w[hash_fetch_vs_bracket_access b] => method(:brackets_without_fetch),
              %w[implicit_method_rescue_vs_explicit_begin_end b] => method(:explicit_begin_rescue),
              %w[inline_rescue_modifier_vs_explicit_rescue_block b] => method(:require_rescue_modifier)
            }
          end

          private

          def require_double_bang(res)
            ok = AstHelpers.find_all(res, Prism::CallNode).any? do |c|
              c.name == :! && c.receiver.is_a?(Prism::CallNode) && c.receiver.name == :!
            end
            AstHelpers.grade(ok, "Expected double negation (!!) in AST")
          end

          def require_safe_nav_chain(res)
            safe_calls = AstHelpers.find_all(res, Prism::CallNode).select(&:safe_navigation?)
            AstHelpers.grade(safe_calls.size >= 2, "Expected at least 2 chained safe navigation (&.) calls")
          end

          def explicit_nil_guard(res)
            no_safe = AstHelpers.find_all(res, Prism::CallNode).none?(&:safe_navigation?)
            has_guard = !AstHelpers.find_all(res, Prism::IfNode).empty? ||
                        !AstHelpers.find_all(res, Prism::UnlessNode).empty?
            AstHelpers.grade(no_safe && has_guard, "Vacuous pass rejected: expected explicit nil guard without &.")
          end

          def fetch_without_brackets(res)
            names = AstHelpers.call_names(res)
            AstHelpers.grade(names.include?(:fetch) && !names.include?(:[]), "Expected :fetch without :[] lookup")
          end

          def brackets_without_fetch(res)
            names = AstHelpers.call_names(res)
            AstHelpers.grade(names.include?(:[]) && !names.include?(:fetch), "Expected :[] without :fetch lookup")
          end

          def explicit_begin_rescue(res)
            ok = AstHelpers.find_all(res, Prism::BeginNode).any? { |b| !b.begin_keyword_loc.nil? }
            AstHelpers.grade(ok, "Expected explicit BeginNode with begin keyword")
          end

          def require_rescue_modifier(res)
            ok = !AstHelpers.find_all(res, Prism::RescueModifierNode).empty?
            AstHelpers.grade(ok, "Expected RescueModifierNode")
          end
        end
      end
    end
  end
end
