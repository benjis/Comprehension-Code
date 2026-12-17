# frozen_string_literal: true

module ComprehensionCode
  module Benchmark
    module PrismChecks
      module FunctionalChecks
        class << self
          def checks
            block_checks.merge(collection_checks)
          end

          private

          def block_checks
            {
              %w[symbol_to_proc_vs_explicit_block a] => method(:require_symbol_to_proc),
              %w[symbol_to_proc_vs_explicit_block b] => method(:explicit_block_params),
              %w[anonymous_block_params_vs_named_params a] => method(:require_anonymous_block_param),
              %w[endless_methods_vs_standard_def_end a] => method(:require_endless_method),
              %w[tap_and_then_pipelines_vs_intermediate_vars a] => method(:require_tap_or_then),
              %w[tap_and_then_pipelines_vs_intermediate_vars b] => method(:local_var_without_tap)
            }
          end

          def collection_checks
            {
              %w[functional_folding_vs_imperative_accumulation a] => method(:require_functional_fold),
              %w[functional_folding_vs_imperative_accumulation b] => method(:imperative_each_accumulation),
              %w[separate_select_map_vs_filter_map a] => method(:select_and_map),
              %w[separate_select_map_vs_filter_map b] => method(:require_filter_map),
              %w[pattern_matching_vs_imperative_destructuring a] => method(:require_case_match),
              %w[pattern_matching_vs_imperative_destructuring b] => method(:if_without_case_match)
            }
          end

          def require_symbol_to_proc(res)
            ok = !AstHelpers.find_all(res, Prism::BlockArgumentNode).empty?
            AstHelpers.grade(ok, "Vacuous pass rejected: expected BlockArgumentNode (&:sym)")
          end

          def explicit_block_params(res)
            no_sym = AstHelpers.find_all(res, Prism::BlockArgumentNode).empty?
            has_params = !AstHelpers.find_all(res, Prism::BlockParametersNode).empty?
            AstHelpers.grade(no_sym && has_params, "Expected explicit BlockParametersNode without &:sym")
          end

          def require_anonymous_block_param(res)
            its = AstHelpers.find_all(res, Prism::ItLocalVariableReadNode)
            nums = AstHelpers.find_all(res, Prism::NumberedParametersNode)
            AstHelpers.grade(!its.empty? || !nums.empty?, "Expected anonymous block parameter (it or _1)")
          end

          def require_endless_method(res)
            ok = AstHelpers.find_all(res, Prism::DefNode).any? { |d| d.end_keyword_loc.nil? }
            AstHelpers.grade(ok, "Expected at least one endless DefNode")
          end

          def require_tap_or_then(res)
            names = AstHelpers.call_names(res)
            AstHelpers.grade(names.include?(:tap) || names.include?(:then), "Expected .tap or .then CallNode")
          end

          def local_var_without_tap(res)
            names = AstHelpers.call_names(res)
            writes = AstHelpers.find_all(res, Prism::LocalVariableWriteNode)
            ok = !names.include?(:tap) && !names.include?(:then) && !writes.empty?
            AstHelpers.grade(ok, "Expected LocalVariableWriteNode without .tap/.then")
          end

          def require_functional_fold(res)
            ok = AstHelpers.call_names(res).intersect?(%i[each_with_object reduce inject to_h])
            AstHelpers.grade(ok, "Vacuous pass rejected: expected each_with_object, reduce, or to_h")
          end

          def imperative_each_accumulation(res)
            names = AstHelpers.call_names(res)
            no_fold = !names.intersect?(%i[each_with_object reduce inject])
            has_each_var = names.include?(:each) && !AstHelpers.find_all(res, Prism::LocalVariableWriteNode).empty?
            AstHelpers.grade(no_fold && has_each_var, "Expected .each with local Hash accumulator")
          end

          def select_and_map(res)
            names = AstHelpers.call_names(res)
            ok = names.include?(:select) && names.include?(:map) && !names.include?(:filter_map)
            AstHelpers.grade(ok, "Expected separate :select and :map calls without :filter_map")
          end

          def require_filter_map(res)
            AstHelpers.grade(AstHelpers.call_names(res).include?(:filter_map), "Expected :filter_map CallNode")
          end

          def require_case_match(res)
            AstHelpers.grade(!AstHelpers.find_all(res, Prism::CaseMatchNode).empty?, "Expected CaseMatchNode")
          end

          def if_without_case_match(res)
            no_match = AstHelpers.find_all(res, Prism::CaseMatchNode).empty?
            has_if = !AstHelpers.find_all(res, Prism::IfNode).empty?
            AstHelpers.grade(no_match && has_if, "Expected IfNode without CaseMatchNode")
          end
        end
      end
    end
  end
end
