# frozen_string_literal: true

module ComprehensionCode
  module Benchmark
    module PrismChecks
      module ScopeModularityChecks
        class << self
          def checks
            {
              %w[explicit_self_vs_implicit_receiver b] => method(:explicit_self_calls),
              %w[explicit_methods_vs_dynamic_metaprogramming a] => method(:explicit_status_defs),
              %w[explicit_methods_vs_dynamic_metaprogramming b] => method(:uses_define_method),
              %w[named_match_data_and_english_globals_vs_perl_magic_vars a] => method(:named_match_capture),
              %w[named_match_data_and_english_globals_vs_perl_magic_vars b] => method(:perl_magic_backrefs)
            }
          end

          private

          def explicit_self_calls(res)
            self_calls = AstHelpers.find_all(res, Prism::CallNode).select do |c|
              c.receiver.is_a?(Prism::SelfNode) && %i[code formatted_price].include?(c.name)
            end
            AstHelpers.grade(self_calls.size >= 2, "Expected explicit self.code and self.formatted_price calls")
          end

          def explicit_status_defs(res)
            def_names = AstHelpers.find_all(res, Prism::DefNode).map(&:name)
            no_dyn = !AstHelpers.call_names(res).include?(:define_method)
            ok = no_dyn && (%i[pending? paid? cancelled?] - def_names).empty?
            AstHelpers.grade(ok, "Expected explicit DefNodes for pending?, paid?, cancelled? without define_method")
          end

          def uses_define_method(res)
            AstHelpers.grade(AstHelpers.call_names(res).include?(:define_method), "Expected :define_method call")
          end

          def named_match_capture(res)
            has_match = AstHelpers.call_names(res).include?(:match)
            has_named_re = AstHelpers.find_all(res, Prism::RegularExpressionNode).any? do |re|
              re.content.include?("(?<")
            end
            AstHelpers.grade(has_match && has_named_re,
                             "Vacuous pass rejected: expected Regexp#match with named captures")
          end

          def perl_magic_backrefs(res)
            ok = !AstHelpers.find_all(res, Prism::NumberedReferenceReadNode).empty?
            AstHelpers.grade(ok, "Expected NumberedReferenceReadNode ($1, $2)")
          end
        end
      end
    end
  end
end
