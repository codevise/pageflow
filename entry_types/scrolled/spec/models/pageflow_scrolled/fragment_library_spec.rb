require 'spec_helper'
require 'pageflow/shared_contexts/fake_translations'

module PageflowScrolled
  RSpec.describe FragmentLibrary do
    describe '.all' do
      it 'includes entries marked as shared fragment library' do
        entry = create(:entry, type_name: 'scrolled', fragment_library: 'shared')

        expect(FragmentLibrary.all.map(&:id)).to eq([entry.id])
      end

      it 'skips entries that are not fragment libraries' do
        create(:entry, type_name: 'scrolled')

        expect(FragmentLibrary.all.to_a).to be_empty
      end

      it 'orders libraries by creation' do
        first = create(:entry, type_name: 'scrolled', fragment_library: 'shared')
        second = create(:entry, type_name: 'scrolled', fragment_library: 'shared')

        expect(FragmentLibrary.all.map(&:id)).to eq([first.id, second.id])
      end

      it 'can be narrowed to account' do
        account = create(:account)
        entry = create(:entry, type_name: 'scrolled', account:, fragment_library: 'shared')
        create(:entry, type_name: 'scrolled', fragment_library: 'shared')

        expect(FragmentLibrary.where(account:).map(&:id)).to eq([entry.id])
      end

      it 'can be emptied' do
        create(:entry, type_name: 'scrolled', fragment_library: 'shared')

        expect(FragmentLibrary.all.none.to_a).to be_empty
      end

      it 'can be merged with entry scope' do
        account = create(:account)
        entry = create(:entry, type_name: 'scrolled', account:, fragment_library: 'shared')
        create(:entry, type_name: 'scrolled', fragment_library: 'shared')

        libraries = FragmentLibrary.all.merge(Pageflow::Entry.where(account:))

        expect(libraries.map(&:id)).to eq([entry.id])
      end

      it 'has fragment library as model' do
        expect(FragmentLibrary.all.model).to eq(FragmentLibrary)
      end
    end

    describe '.all.find' do
      it 'returns library with id' do
        entry = create(:entry, type_name: 'scrolled', fragment_library: 'shared')

        library = FragmentLibrary.all.find(entry.id)

        expect(library.id).to eq(entry.id)
      end

      it 'raises not found for entry that is not a fragment library' do
        entry = create(:entry, type_name: 'scrolled')

        expect {
          FragmentLibrary.all.find(entry.id)
        }.to raise_error(ActiveRecord::RecordNotFound)
      end
    end

    describe '#chapters' do
      it 'returns chapters of library draft' do
        entry = create(:entry, type_name: 'scrolled', fragment_library: 'shared')
        chapter = create(:scrolled_chapter, revision: entry.draft)
        library = FragmentLibrary.new(Pageflow::DraftEntry.new(entry))

        expect(library.content.chapters).to eq([chapter])
      end
    end

    describe '.shared_for_account' do
      it 'returns oldest shared library of account' do
        account = create(:account)
        entry = create(:entry, type_name: 'scrolled', account:, fragment_library: 'shared')
        create(:entry, type_name: 'scrolled', account:, fragment_library: 'shared')

        library = FragmentLibrary.shared_for_account(account)

        expect(library.id).to eq(entry.id)
      end

      it 'returns unpersisted library if account has none yet' do
        account = create(:account)
        create(:entry, type_name: 'scrolled', fragment_library: 'shared')

        library = FragmentLibrary.shared_for_account(account)

        expect(library).not_to be_persisted
        expect(library.account).to eq(account)
      end
    end

    describe '.available_for' do
      it 'includes default library and libraries assigned to entry' do
        account = create(:account)
        default_library_entry = create(:entry, :fragment_library, type_name: 'scrolled', account:)
        assigned_library_entry = create(:entry, :fragment_library, type_name: 'scrolled', account:)
        create(:entry, :fragment_library, type_name: 'scrolled', account:)
        entry = create(:entry, type_name: 'scrolled', account:)
        entry.fragment_library_entries << assigned_library_entry

        libraries = FragmentLibrary.available_for(entry)

        expect(libraries.map(&:id)).to eq([default_library_entry.id, assigned_library_entry.id])
      end
    end

    describe '.for_extraction' do
      it 'returns assigned library with given id' do
        account = create(:account)
        create(:entry, :fragment_library, type_name: 'scrolled', account:)
        entry = create(:entry, type_name: 'scrolled', account:)
        library_entry = create(:entry, :fragment_library, type_name: 'scrolled', account:,
                                                          assigned_to: entry)

        library = FragmentLibrary.for_extraction(entry:, library_id: library_entry.id.to_s)

        expect(library.id).to eq(library_entry.id)
      end

      it 'raises not found for library not assigned to entry' do
        account = create(:account)
        create(:entry, :fragment_library, type_name: 'scrolled', account:)
        library_entry = create(:entry, :fragment_library, type_name: 'scrolled', account:)
        entry = create(:entry, type_name: 'scrolled', account:)

        expect {
          FragmentLibrary.for_extraction(entry:, library_id: library_entry.id.to_s)
        }.to raise_error(ActiveRecord::RecordNotFound)
      end

      it 'raises not found for library of other account' do
        entry = create(:entry, type_name: 'scrolled')
        library_entry = create(:entry, :fragment_library, type_name: 'scrolled')

        expect {
          FragmentLibrary.for_extraction(entry:, library_id: library_entry.id.to_s)
        }.to raise_error(ActiveRecord::RecordNotFound)
      end

      it 'returns unpersisted library with given title' do
        account = create(:account)
        create(:entry, type_name: 'scrolled', account:, fragment_library: 'shared')
        entry = create(:entry, type_name: 'scrolled', account:)

        library = FragmentLibrary.for_extraction(entry:, new_library_title: 'Election')

        expect(library).not_to be_persisted
        expect(library.account).to eq(account)
      end

      it 'falls back to oldest shared library of account' do
        account = create(:account)
        library_entry = create(:entry, :fragment_library, type_name: 'scrolled', account:)
        entry = create(:entry, type_name: 'scrolled', account:)

        library = FragmentLibrary.for_extraction(entry:, library_id: '', new_library_title: ' ')

        expect(library.id).to eq(library_entry.id)
      end
    end

    describe '#persist!' do
      include_context 'fake translations'

      before do
        translation(:de, 'pageflow_scrolled.fragment_library.title', 'Geteilte Fragmente')
        translation(:en, 'pageflow_scrolled.fragment_library.title', 'Shared fragments')
      end

      it 'creates shared library entry for account' do
        account = create(:account)
        library = FragmentLibrary.shared_for_account(account)

        library.persist!(locale: 'en')

        expect(library).to be_persisted
        expect(library.entry.to_model).to have_attributes(account:,
                                                          type_name: 'scrolled',
                                                          fragment_library: 'shared')
      end

      it 'keeps existing entry' do
        account = create(:account)
        entry = create(:entry, type_name: 'scrolled', account:, fragment_library: 'shared')
        library = FragmentLibrary.shared_for_account(account)

        library.persist!(locale: 'en')

        expect(library.entry.id).to eq(entry.id)
      end

      it 'uses generated title in given locale' do
        library = FragmentLibrary.shared_for_account(create(:account))

        library.persist!(locale: 'de')

        expect(library.entry.to_model.title).to eq('Geteilte Fragmente')
      end

      it 'falls back to English for other locales' do
        library = FragmentLibrary.shared_for_account(create(:account))

        library.persist!(locale: 'fr')

        expect(library.entry.to_model.title).to eq('Shared fragments')
      end

      it 'assigns new library to source entry' do
        entry = create(:entry, type_name: 'scrolled')
        library = FragmentLibrary.for_extraction(entry:, new_library_title: 'Election')

        library.persist!(locale: 'en', source_entry: entry)

        expect(entry.fragment_library_entries).to eq([library.entry.to_model])
      end

      it 'does not assign new library to source library' do
        source_library_entry = create(:entry, :fragment_library, type_name: 'scrolled')
        library = FragmentLibrary.for_extraction(entry: source_library_entry,
                                                 new_library_title: 'Election')

        library.persist!(locale: 'en', source_entry: source_library_entry)

        expect(source_library_entry.fragment_library_entries).to be_empty
      end

      it 'does not assign default library to source entry' do
        entry = create(:entry, type_name: 'scrolled')
        library = FragmentLibrary.shared_for_account(entry.account)

        library.persist!(locale: 'en', source_entry: entry)

        expect(entry.fragment_library_entries).to be_empty
      end

      it 'uses title of new library' do
        library = FragmentLibrary.for_extraction(entry: create(:entry, type_name: 'scrolled'),
                                                 new_library_title: ' Election ')

        library.persist!(locale: 'en')

        expect(library.entry.to_model.title).to eq('Election')
      end
    end
  end
end
