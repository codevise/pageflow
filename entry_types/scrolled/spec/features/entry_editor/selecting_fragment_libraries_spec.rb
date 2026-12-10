require 'spec_helper'

require 'pageflow/dom'

RSpec.feature 'as account publisher, selecting fragment libraries' do
  scenario 'assigning library to entry' do
    account = create(:account)
    entry = create(:entry, type_name: 'scrolled', account:, with_feature: 'fragments')
    create(:entry, :fragment_library, type_name: 'scrolled', account:)
    library = create(:entry, :fragment_library, type_name: 'scrolled', account:, title: 'Templates')
    Pageflow::Dom::Admin::Page.sign_in_as(:publisher, on: account)

    visit(admin_entry_path(entry))
    find('.entry_actions [data-rel=fragment_libraries]').click
    check('Templates')
    click_button(I18n.t('pageflow.admin.entries.fragment_libraries_form.submit'))

    expect(entry.reload.fragment_library_entries).to eq([library])
  end

  scenario 'menu item is hidden when fragments feature is disabled' do
    account = create(:account)
    entry = create(:entry, type_name: 'scrolled', account:)
    create(:entry, :fragment_library, type_name: 'scrolled', account:)
    create(:entry, :fragment_library, type_name: 'scrolled', account:)
    Pageflow::Dom::Admin::Page.sign_in_as(:publisher, on: account)

    visit(admin_entry_path(entry))

    expect(page).not_to have_selector('[data-rel=fragment_libraries]')
  end

  scenario 'menu item is hidden for fragment libraries' do
    account = create(:account)
    create(:entry, :fragment_library, type_name: 'scrolled', account:)
    entry = create(:entry, :fragment_library,
                   type_name: 'scrolled',
                   account:,
                   with_feature: 'fragments')
    Pageflow::Dom::Admin::Page.sign_in_as(:publisher, on: account)

    visit(admin_entry_path(entry))

    expect(page).not_to have_selector('[data-rel=fragment_libraries]')
  end

  scenario 'menu item is hidden when account has no libraries besides default' do
    account = create(:account)
    entry = create(:entry, type_name: 'scrolled', account:, with_feature: 'fragments')
    create(:entry, :fragment_library, type_name: 'scrolled', account:)
    Pageflow::Dom::Admin::Page.sign_in_as(:publisher, on: account)

    visit(admin_entry_path(entry))

    expect(page).not_to have_selector('[data-rel=fragment_libraries]')
  end
end
