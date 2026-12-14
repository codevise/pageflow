require 'spec_helper'

feature 'as account publisher, opening entry menus' do
  scenario 'opening actions menu closes notification menu', js: true do
    account = create(:account)
    entry = create(:entry, account:, with_feature: 'commenting')
    Dom::Admin::Page.sign_in_as(:publisher, on: account)

    visit(admin_entry_path(entry))
    find('.entry_comment_notifications .dropdown_menu_button').click
    find('.entry_actions .dropdown_menu_button').click

    expect(page).to have_selector('.entry_actions .dropdown_menu_list')
    expect(page).not_to have_selector('.entry_comment_notifications .dropdown_menu_list')
  end
end
