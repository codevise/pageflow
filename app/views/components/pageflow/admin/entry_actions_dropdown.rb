module Pageflow
  module Admin
    # @api private
    class EntryActionsDropdown < ActiveAdmin::Views::DropdownMenu
      builder_method :entry_actions_dropdown

      SCOPE = 'pageflow.admin.entries'.freeze

      def build(entry)
        @entry = entry

        # Active Admin's initializer collapses the menu of anything
        # classed dropdown_menu, and passing a class here replaces the
        # one the component adds for itself.
        super(I18n.t("#{SCOPE}.actions_menu"),
              class: 'dropdown_menu entry_actions')

        edit_item
        duplicate_item
        registered_items
        separator if @menu.children.any? && dangerous_items?
        depublish_item
        delete_item
      end

      def to_s
        @menu.children? ? super : ''
      end

      private

      def edit_item
        return unless authorized?(:update, @entry)

        item(localizer.t(:edit_model), edit_admin_entry_path(@entry), data: {rel: 'edit'})
      end

      def duplicate_item
        return unless authorized?(:duplicate, @entry)

        item(I18n.t("#{SCOPE}.duplicate"),
             duplicate_admin_entry_path(@entry),
             data: {rel: 'duplicate'})
      end

      def registered_items
        Pageflow.config_for(@entry).admin_action_menu_items.find_all_for(:entry).each do |menu_item|
          next unless authorized?(menu_item.ability, @entry) && menu_item.display?(@entry)

          item(menu_item.label,
               menu_item.path(helpers, @entry),
               data: {rel: menu_item.name})
        end
      end

      def depublish_item
        return unless depublishable?

        item(I18n.t("#{SCOPE}.depublish"),
             pageflow.current_entry_revisions_path(@entry),
             method: :delete,
             data: {rel: 'depublish', confirm: I18n.t("#{SCOPE}.confirm_depublish")})
      end

      def delete_item
        return unless authorized?(:destroy, @entry)

        item(localizer.t(:delete_model),
             admin_entry_path(@entry),
             method: :delete,
             data: {rel: 'delete', confirm: localizer.t(:delete_confirmation)})
      end

      def dangerous_items?
        depublishable? || authorized?(:destroy, @entry)
      end

      def depublishable?
        @entry.published? && authorized?(:publish, @entry)
      end

      def separator
        within @menu do
          li('', class: 'separator')
        end
      end

      def localizer
        ActiveAdmin::Localizers::ResourceLocalizer.new(:entry,
                                                       I18n.t('activerecord.models.entry.one'))
      end
    end
  end
end
