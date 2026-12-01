# frozen_string_literal: true

require_relative '../queries/query'

module Lowkey
  # Notes the constants a file assigns, like "Tag = Data.define" or "COUNT = 5" in a class, by their full name. And the
  # constants it uses, like "Tag.new", by the namespace they're used in, so a loader can find where each is defined.
  class ConstantVisitor
    include Query

    def initialize(file_proxy:, parent_map:)
      @file_proxy = file_proxy
      @parent_map = parent_map
    end

    # A path like "Shapes::CORNERS = 4" is noted as it's written, as Ruby looks up its first constant from the top.
    def assign(node)
      namespace = namespace(node:, parent_map:) || return
      return @file_proxy.constants << node.target.slice.delete_prefix('::') if node.respond_to?(:target)

      @file_proxy.constants << (namespace == 'Object' ? node.name.to_s : "#{namespace}::#{node.name}")
    end

    # "Tag" used in class Shelf is noted as "Shelf::Tag", which is Shelf::Tag if there's one and otherwise Tag.
    # A path like "Shapes::SIDES" is noted as it's written, as Ruby looks up its first constant from the namespace.
    def use(node)
      return if definition_name?(node)

      namespace = namespace(node:, parent_map:) || return
      name = node.is_a?(Prism::ConstantPathNode) ? full_name(node) : node.name.to_s
      return unless name
      # A path from the top level, like "::Float::INFINITY", is looked up from there wherever it's used.
      return @file_proxy.upsert_dependency(namespace: name.delete_prefix('::')) if name.start_with?('::') || namespace == 'Object'

      @file_proxy.upsert_dependency(namespace: "#{namespace}::#{name}")
    end

    private

    attr_reader :parent_map

    # The name in "class Shelf", "module Shapes" or "Shapes::CORNERS = 4" is what the file defines rather than uses.
    def definition_name?(node)
      parent = parent_map[node]
      return parent.constant_path.equal?(node) if parent.is_a?(Prism::ClassNode) || parent.is_a?(Prism::ModuleNode)

      parent.respond_to?(:target) && parent.target.equal?(node)
    end

    # Nil for a path through something other than constants, like "klass::NAME", or one Prism couldn't parse.
    def full_name(node)
      node.full_name
    rescue *path_errors
      nil
    end

    # Prism 2 renamed MissingNodesInConstantPathError to ErrorRecoveryNodesInConstantPathError.
    def path_errors
      @path_errors ||= %i[DynamicPartsInConstantPathError MissingNodesInConstantPathError ErrorRecoveryNodesInConstantPathError]
                       .filter_map { |error| Prism::ConstantPathNode.const_get(error) if Prism::ConstantPathNode.const_defined?(error) }
    end
  end
end
