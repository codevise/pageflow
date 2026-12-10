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
    end
  end
end
