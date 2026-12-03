require 'spec_helper'

module PageflowScrolled
  RSpec.describe Fragment::Collection do
    describe '#find' do
      it 'returns sections fragment for chapter without kind' do
        library_entry = create(:entry, type_name: 'scrolled', fragment_library: 'shared')
        chapter = create(:scrolled_chapter, revision: library_entry.draft)

        fragment = library_for(library_entry).fragments.find(chapter.perma_id)

        expect(fragment).to be_a(SectionsFragment)
        expect(fragment.chapter).to eq(chapter)
      end

      it 'returns content elements fragment for chapter with kind' do
        library_entry = create(:entry, type_name: 'scrolled', fragment_library: 'shared')
        chapter = create(:scrolled_chapter,
                         revision: library_entry.draft,
                         configuration: {'fragment' => {'kind' => 'contentElements'}})

        fragment = library_for(library_entry).fragments.find(chapter.perma_id)

        expect(fragment).to be_a(ContentElementsFragment)
      end

      it 'accepts perma id as string' do
        library_entry = create(:entry, type_name: 'scrolled', fragment_library: 'shared')
        chapter = create(:scrolled_chapter, revision: library_entry.draft)

        fragment = library_for(library_entry).fragments.find(chapter.perma_id.to_s)

        expect(fragment.chapter).to eq(chapter)
      end

      it 'raises not found for unknown perma id' do
        library_entry = create(:entry, type_name: 'scrolled', fragment_library: 'shared')

        expect {
          library_for(library_entry).fragments.find(404)
        }.to raise_error(ActiveRecord::RecordNotFound)
      end

      it 'raises not found for chapter with unknown kind' do
        library_entry = create(:entry, type_name: 'scrolled', fragment_library: 'shared')
        chapter = create(:scrolled_chapter,
                         revision: library_entry.draft,
                         configuration: {'fragment' => {'kind' => 'unknown'}})

        expect {
          library_for(library_entry).fragments.find(chapter.perma_id)
        }.to raise_error(ActiveRecord::RecordNotFound)
      end

      it 'raises not found for fragment of other type' do
        library_entry = create(:entry, type_name: 'scrolled', fragment_library: 'shared')
        chapter = create(:scrolled_chapter, revision: library_entry.draft)

        expect {
          library_for(library_entry).content_elements_fragments.find(chapter.perma_id)
        }.to raise_error(ActiveRecord::RecordNotFound)
      end
    end

    describe '#extract_from' do
      it 'persists library on first extraction' do
        account = create(:account)
        entry = create(:entry, type_name: 'scrolled', account:)
        section = create(:section, revision: entry.draft)
        library = FragmentLibrary.shared_for_account(account)

        library.sections_fragments.extract_from(entry: Pageflow::DraftEntry.new(entry),
                                                sections: [section],
                                                title: nil,
                                                category: nil)

        expect(library).to be_persisted
        expect(library.entry.to_model).to have_attributes(account:, fragment_library: 'shared')
      end

      it 'uses locale of entry for title of new library' do
        account = create(:account)
        entry = create(:entry, type_name: 'scrolled', account:, draft_attributes: {locale: 'de'})
        section = create(:section, revision: entry.draft)
        library = FragmentLibrary.shared_for_account(account)

        library.sections_fragments.extract_from(entry: Pageflow::DraftEntry.new(entry),
                                                sections: [section],
                                                title: nil,
                                                category: nil)

        expect(library.entry.to_model.title)
          .to eq(FragmentLibrary.default_title(locale: 'de'))
      end

      it 'appends fragment chapter with title and category' do
        library_entry = create(:entry, type_name: 'scrolled', fragment_library: 'shared')
        create(:scrolled_chapter, revision: library_entry.draft, position: 0,
                                  configuration: {'title' => 'Intro'})
        entry = create(:entry, type_name: 'scrolled')
        section = create(:section, revision: entry.draft)
        library = library_for(library_entry)

        library.sections_fragments.extract_from(entry: Pageflow::DraftEntry.new(entry),
                                                sections: [section],
                                                title: ' Outro ',
                                                category: ' Outros ')

        expect(library.content.chapters.map(&:configuration))
          .to eq([{'title' => 'Intro'},
                  {'title' => 'Outro', 'fragment' => {'category' => 'Outros'}}])
      end

      it 'omits blank title and category' do
        library_entry = create(:entry, type_name: 'scrolled', fragment_library: 'shared')
        entry = create(:entry, type_name: 'scrolled')
        section = create(:section, revision: entry.draft)
        library = library_for(library_entry)

        library.sections_fragments.extract_from(entry: Pageflow::DraftEntry.new(entry),
                                                sections: [section],
                                                title: ' ',
                                                category: '')

        expect(library.content.chapters.first.configuration).to eq({})
      end

      it 'stores kind of fragment type next to category' do
        library_entry = create(:entry, type_name: 'scrolled', fragment_library: 'shared')
        entry = create(:entry, type_name: 'scrolled')
        content_element = create(:content_element, revision: entry.draft)
        library = library_for(library_entry)

        library.content_elements_fragments.extract_from(entry: Pageflow::DraftEntry.new(entry),
                                                        content_elements: [content_element],
                                                        title: 'Quote',
                                                        category: 'Quotes')

        expect(library.content.chapters.first.configuration)
          .to eq('title' => 'Quote',
                 'fragment' => {'kind' => 'contentElements', 'category' => 'Quotes'})
      end

      it 'returns fragment of type with copied content' do
        library_entry = create(:entry, type_name: 'scrolled', fragment_library: 'shared')
        entry = create(:entry, type_name: 'scrolled')
        section = create(:section, revision: entry.draft)
        create(:content_element, :heading, section:)
        library = library_for(library_entry)

        fragment = library.sections_fragments.extract_from(entry: Pageflow::DraftEntry.new(entry),
                                                           sections: [section],
                                                           title: 'Intro',
                                                           category: nil)

        expect(fragment).to be_a(SectionsFragment)
        expect(library.content.content_elements.map(&:type_name)).to eq(%w[heading])
      end
    end

    def library_for(entry)
      FragmentLibrary.new(Pageflow::DraftEntry.new(entry))
    end
  end
end
