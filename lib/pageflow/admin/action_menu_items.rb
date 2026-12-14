module Pageflow
  module Admin
    # A registry of additional items for the actions menu on admin
    # resource pages.
    #
    # @since 17.3
    class ActionMenuItems
      # @api private
      def initialize
        @action_menu_items = {}
      end

      # Add an item to the actions menu of a resource. The label is
      # looked up via the translation key
      # `pageflow.admin.action_menu_items.<resource_name>.<name>`.
      #
      # @param resource_name [Symbol] Only `:entry` has an actions
      #   menu so far.
      # @param name [Symbol] Unique identifier. Also used as
      #   `data-rel` attribute of the link.
      # @param options [Hash]
      # @option options [Symbol, Proc] :path Name of a route helper or
      #   a lambda that receives the view context and the resource.
      #   Defaults to the path of the member action of the same name,
      #   e.g. `<name>_admin_entry_path`.
      # @option options [Symbol] :ability (`:update`) Ability the
      #   current user needs for the resource. Pass the ability the
      #   member action authorizes.
      # @option options [Proc] :if Lambda that receives the resource
      #   and returns whether to display the item.
      def register(resource_name, name, options = {})
        (@action_menu_items[resource_name] ||= {})[name] =
          ActionMenuItem.new(resource_name, name, options)
      end

      # @api private
      def find_all_for(resource_name)
        @action_menu_items.fetch(resource_name, {}).values
      end
    end
  end
end
