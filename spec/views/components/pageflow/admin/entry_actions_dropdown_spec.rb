require 'spec_helper'

module Pageflow
  module Admin
    describe EntryActionsDropdown, type: :view_component do
      it 'separates depublish and delete from other items' do
        entry = create(:entry, :published)
        allow(helper).to receive(:authorized?).and_return(true)

        render(entry)

        expect(rendered)
          .to have_selector('.dropdown_menu_list li:has([data-rel=duplicate]) + ' \
                            'li.separator + li [data-rel=depublish]')
      end

      it 'does not render separator without items above' do
        entry = create(:entry, :published)
        allow(helper).to receive(:authorized?) { |action, _| action == :destroy }

        render(entry)

        expect(rendered).to have_selector('.dropdown_menu_list [data-rel=delete]')
        expect(rendered).not_to have_selector('.dropdown_menu_list .separator')
      end

      it 'supports resource specific Active Admin translation for edit item' do
        I18n.backend.store_translations(:en, active_admin: {
                                          resources: {entry: {edit_model: 'Rename'}}
                                        })
        entry = create(:entry)
        allow(helper).to receive(:authorized?).and_return(true)

        render(entry)

        expect(rendered).to have_selector('[data-rel=edit]', text: 'Rename')
      ensure
        I18n.reload!
      end

      it 'renders registered menu items before separator' do
        pageflow_configure do |config|
          config.admin_action_menu_items.register(:entry, :custom,
                                                  path: ->(_, entry) { "/custom/#{entry.id}" })
        end
        entry = create(:entry, :published)
        allow(helper).to receive(:authorized?).and_return(true)

        render(entry)

        expect(rendered)
          .to have_selector('li:has([data-rel=duplicate]) + ' \
                            "li [data-rel=custom][href='/custom/#{entry.id}']")
        expect(rendered)
          .to have_selector('li:has([data-rel=custom]) + li.separator')
      end

      it 'uses conventional translation key as label' do
        I18n.backend.store_translations(:en, pageflow: {
                                          admin: {action_menu_items: {entry: {custom: 'Custom'}}}
                                        })
        pageflow_configure do |config|
          config.admin_action_menu_items.register(:entry, :custom, path: ->(*) { '/custom' })
        end
        entry = create(:entry)
        allow(helper).to receive(:authorized?).and_return(true)

        render(entry)

        expect(rendered).to have_selector('[data-rel=custom]', text: 'Custom')
      ensure
        I18n.reload!
      end

      it 'links to member action of same name by default' do
        pageflow_configure do |config|
          config.admin_action_menu_items.register(:entry, :custom)
        end
        entry = create(:entry)
        allow(helper).to receive(:authorized?).and_return(true)
        allow(helper).to receive(:custom_admin_entry_path) { |e| "/admin/entries/#{e.id}/custom" }

        render(entry)

        expect(rendered)
          .to have_selector("[data-rel=custom][href='/admin/entries/#{entry.id}/custom']")
      end

      it 'requires update ability by default' do
        pageflow_configure do |config|
          config.admin_action_menu_items.register(:entry, :custom, path: ->(*) { '/custom' })
        end
        entry = create(:entry)
        allow(helper).to receive(:authorized?) { |action, _| action == :duplicate }

        render(entry)

        expect(rendered).not_to have_selector('[data-rel=custom]')
      end

      it 'supports requiring custom ability' do
        pageflow_configure do |config|
          config.admin_action_menu_items.register(:entry, :custom,
                                                  path: ->(*) { '/custom' },
                                                  ability: :customize)
        end
        entry = create(:entry)
        allow(helper).to receive(:authorized?) { |action, _| action == :customize }

        render(entry)

        expect(rendered).to have_selector('[data-rel=custom]')
      end

      it 'supports condition' do
        pageflow_configure do |config|
          config.admin_action_menu_items.register(:entry, :custom,
                                                  path: ->(*) { '/custom' },
                                                  if: ->(entry) { entry.published? })
        end
        entry = create(:entry)
        published_entry = create(:entry, :published)
        allow(helper).to receive(:authorized?).and_return(true)

        render(entry)

        expect(rendered).not_to have_selector('[data-rel=custom]')

        render(published_entry)

        expect(rendered).to have_selector('[data-rel=custom]')
      end

      it 'supports registering menu items in features' do
        pageflow_configure do |config|
          config.features.register('custom_feature') do |feature_config|
            feature_config.admin_action_menu_items.register(:entry, :custom,
                                                            path: ->(*) { '/custom' })
          end
        end
        entry = create(:entry, with_feature: 'custom_feature')
        entry_without_feature = create(:entry)
        allow(helper).to receive(:authorized?).and_return(true)

        render(entry)

        expect(rendered).to have_selector('[data-rel=custom]')

        render(entry_without_feature)

        expect(rendered).not_to have_selector('[data-rel=custom]')
      end

      it 'supports registering menu items in entry type features' do
        pageflow_configure do |config|
          entry_type = TestEntryType.register(config, name: 'test')

          config.for_entry_type(entry_type) do |entry_type_config|
            entry_type_config.features.register('custom_feature') do |feature_config|
              feature_config.admin_action_menu_items.register(:entry, :custom,
                                                              path: ->(*) { '/custom' })
            end
          end
        end
        entry = create(:entry, type_name: 'test', with_feature: 'custom_feature')
        allow(helper).to receive(:authorized?).and_return(true)

        render(entry)

        expect(rendered).to have_selector('[data-rel=custom]')
      end

      it 'renders nothing if no items are available' do
        pageflow_configure do |config|
          config.admin_action_menu_items.register(:entry, :custom,
                                                  path: ->(*) { '/custom' },
                                                  ability: :customize,
                                                  if: ->(entry) { entry.published? })
        end
        entry = create(:entry)
        allow(helper).to receive(:authorized?) { |action, _| action == :customize }

        render(entry)

        expect(rendered).not_to have_selector('.entry_actions')
      end
    end
  end
end
