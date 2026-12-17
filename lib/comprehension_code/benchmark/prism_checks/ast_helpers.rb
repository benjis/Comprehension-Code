# frozen_string_literal: true

require "prism"

module ComprehensionCode
  module Benchmark
    module PrismChecks
      class AstHelpers
        class << self
          def find_all(root, node_class)
            node = root.respond_to?(:value) ? root.value : root
            matches = []
            walk(node, node_class, matches)
            matches
          end

          def call_names(root)
            find_all(root, Prism::CallNode).map(&:name)
          end

          def grade(passed, reason)
            return GradeResult.new(status: "pass", offenses_count: 0, failure_reason: nil) if passed

            GradeResult.new(status: "style_fail", offenses_count: 1, failure_reason: reason)
          end

          private

          def walk(node, node_class, matches)
            return if node.nil?

            matches << node if node.is_a?(node_class)
            node.compact_child_nodes.each { |child| walk(child, node_class, matches) }
          end
        end
      end
    end
  end
end
