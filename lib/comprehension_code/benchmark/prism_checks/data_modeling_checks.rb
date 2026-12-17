# frozen_string_literal: true

module ComprehensionCode
  module Benchmark
    module PrismChecks
      module DataModelingChecks
        BANG_MUTATORS = %i[map! uniq! strip! downcase! collect! compact!].freeze

        class << self
          def checks
            {
              %w[struct_and_data_vs_explicit_classes a] => method(:uses_data_or_struct),
              %w[struct_and_data_vs_explicit_classes b] => method(:explicit_class_with_init),
              %w[keyword_arguments_vs_positional_defaults a] => method(:uses_keyword_params),
              %w[keyword_arguments_vs_positional_defaults b] => method(:uses_positional_params),
              %w[immutable_transformations_vs_in_place_mutation a] => method(:no_bang_mutators),
              %w[immutable_transformations_vs_in_place_mutation b] => method(:require_bang_mutator)
            }
          end

          private

          def uses_data_or_struct(res)
            AstHelpers.grade(data_or_struct_call?(res), "Expected Data.define or Struct.new call")
          end

          def explicit_class_with_init(res)
            has_class = !AstHelpers.find_all(res, Prism::ClassNode).empty?
            has_init = AstHelpers.find_all(res, Prism::DefNode).any? { |d| d.name == :initialize }
            ok = has_class && has_init && !data_or_struct_call?(res)
            AstHelpers.grade(ok, "Expected explicit ClassNode with def initialize and no Data.define/Struct.new")
          end

          def data_or_struct_call?(res)
            AstHelpers.find_all(res, Prism::CallNode).any? do |c|
              %i[define new].include?(c.name) && %i[Data Struct].include?(c.receiver&.name)
            end
          end

          def uses_keyword_params(res)
            req = AstHelpers.find_all(res, Prism::RequiredKeywordParameterNode)
            opt = AstHelpers.find_all(res, Prism::OptionalKeywordParameterNode)
            AstHelpers.grade(!req.empty? || !opt.empty?, "Expected keyword parameters in DefNode")
          end

          def uses_positional_params(res)
            no_kw = AstHelpers.find_all(res, Prism::RequiredKeywordParameterNode).empty? &&
                    AstHelpers.find_all(res, Prism::OptionalKeywordParameterNode).empty?
            has_pos = !AstHelpers.find_all(res, Prism::RequiredParameterNode).empty? ||
                      !AstHelpers.find_all(res, Prism::OptionalParameterNode).empty?
            AstHelpers.grade(no_kw && has_pos, "Expected positional parameters without keyword parameters")
          end

          def no_bang_mutators(res)
            ok = !AstHelpers.call_names(res).intersect?(BANG_MUTATORS)
            AstHelpers.grade(ok, "Expected non-mutating calls without bang mutators")
          end

          def require_bang_mutator(res)
            ok = AstHelpers.call_names(res).intersect?(BANG_MUTATORS)
            AstHelpers.grade(ok, "Expected at least one bang mutator call (e.g., map!, uniq!)")
          end
        end
      end
    end
  end
end
