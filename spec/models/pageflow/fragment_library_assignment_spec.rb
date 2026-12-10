require 'spec_helper'

module Pageflow
  describe FragmentLibraryAssignment do
    it 'is valid for library of same account' do
      account = create(:account)
      entry = create(:entry, account:)
      library_entry = create(:entry, :fragment_library, account:)

      assignment = FragmentLibraryAssignment.new(subject: entry, library_entry:)

      expect(assignment).to be_valid
    end

    it 'is invalid for entry that is not a library' do
      account = create(:account)
      entry = create(:entry, account:)
      other_entry = create(:entry, account:)

      assignment = FragmentLibraryAssignment.new(subject: entry, library_entry: other_entry)

      expect(assignment).not_to be_valid
    end

    it 'is invalid for library of other account' do
      entry = create(:entry)
      library_entry = create(:entry, :fragment_library)

      assignment = FragmentLibraryAssignment.new(subject: entry, library_entry:)

      expect(assignment).not_to be_valid
    end

    it 'is invalid for library as subject' do
      account = create(:account)
      library = create(:entry, :fragment_library, account:)
      other_library = create(:entry, :fragment_library, account:)

      assignment = FragmentLibraryAssignment.new(subject: library, library_entry: other_library)

      expect(assignment).not_to be_valid
    end

    it 'supports entry templates as subject' do
      account = create(:account)
      entry_template = create(:entry_template, site: account.default_site)
      library_entry = create(:entry, :fragment_library, account:)

      assignment = FragmentLibraryAssignment.new(subject: entry_template, library_entry:)

      expect(assignment).to be_valid
    end

    it 'is invalid for library of other account than entry template' do
      entry_template = create(:entry_template)
      library_entry = create(:entry, :fragment_library)

      assignment = FragmentLibraryAssignment.new(subject: entry_template, library_entry:)

      expect(assignment).not_to be_valid
    end

    it 'is deleted with library entry' do
      account = create(:account)
      entry = create(:entry, account:)
      library_entry = create(:entry, :fragment_library, account:, assigned_to: entry)

      library_entry.destroy

      expect(entry.reload.fragment_library_entries).to be_empty
    end

    it 'is deleted with entry' do
      account = create(:account)
      entry = create(:entry, account:)
      create(:entry, :fragment_library, account:, assigned_to: entry)

      entry.destroy

      expect(FragmentLibraryAssignment.count).to eq(0)
    end

    it 'is deleted with entry template' do
      account = create(:account)
      entry_template = create(:entry_template, site: account.default_site)
      create(:entry, :fragment_library, account:, assigned_to: entry_template)

      entry_template.destroy

      expect(FragmentLibraryAssignment.count).to eq(0)
    end
  end
end
