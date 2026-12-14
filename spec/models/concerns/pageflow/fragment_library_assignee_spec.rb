require 'spec_helper'

module Pageflow
  describe FragmentLibraryAssignee do
    describe '#assignable_fragment_library_entries' do
      it 'returns libraries of same account and entry type' do
        account = create(:account)
        library = create(:entry, :fragment_library, account:)
        create(:entry, :fragment_library)
        entry_template = create(:entry_template, site: account.default_site,
                                                 entry_type_name: 'paged')

        expect(entry_template.assignable_fragment_library_entries).to eq([library])
      end
    end

    describe '#assign_fragment_library_entries' do
      it 'assigns libraries with given ids' do
        account = create(:account)
        library = create(:entry, :fragment_library, account:)
        entry = create(:entry, account:)

        entry.assign_fragment_library_entries([library.id])

        expect(entry.reload.fragment_library_entries).to eq([library])
      end

      it 'ignores libraries that are not assignable' do
        account = create(:account)
        library_of_other_account = create(:entry, :fragment_library)
        non_library_entry = create(:entry, account:)
        entry = create(:entry, account:)

        entry.assign_fragment_library_entries([library_of_other_account.id, non_library_entry.id])

        expect(entry.reload.fragment_library_entries).to be_empty
      end
    end
  end
end
