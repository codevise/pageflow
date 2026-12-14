module Pageflow
  module Admin
    # @api private
    class ActionMenuItem
      attr_reader :name, :ability

      def initialize(resource_name, name, options)
        @resource_name = resource_name
        @name = name
        @path = options.fetch(:path, :"#{name}_admin_#{resource_name}_path")
        @ability = options.fetch(:ability, :update)
        @condition = options[:if]
      end

      def label
        I18n.t(name, scope: ['pageflow.admin.action_menu_items', @resource_name])
      end

      def path(view_context, resource)
        if @path.respond_to?(:call)
          @path.call(view_context, resource)
        else
          view_context.send(@path, resource)
        end
      end

      def display?(resource)
        !@condition || @condition.call(resource)
      end
    end
  end
end
