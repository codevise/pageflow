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

    describe '#copy_sections_to' do
      it 'copies sections of fragment chapter to end of chapter' do
        library_entry = create(:entry, type_name: 'scrolled', fragment_library: 'shared')
        fragment = create(:scrolled_chapter, revision: library_entry.draft)
        create(:section, chapter: fragment, configuration: {'layout' => 'left'})
        entry = create(:entry, type_name: 'scrolled')
        chapter = create(:scrolled_chapter, revision: entry.draft)
        create(:section, chapter:, position: 0)
        library = FragmentLibrary.new(Pageflow::DraftEntry.new(library_entry))

        sections = library.copy_sections_to(fragment_perma_id: fragment.perma_id,
                                            entry: Pageflow::DraftEntry.new(entry),
                                            chapter:)

        expect(chapter.sections.reload.map(&:configuration))
          .to match([anything, include('layout' => 'left')])
        expect(sections).to eq([chapter.sections.last])
      end

      it 'raises not found for unknown fragment' do
        library_entry = create(:entry, type_name: 'scrolled', fragment_library: 'shared')
        entry = create(:entry, type_name: 'scrolled')
        chapter = create(:scrolled_chapter, revision: entry.draft)
        library = FragmentLibrary.new(Pageflow::DraftEntry.new(library_entry))

        expect {
          library.copy_sections_to(fragment_perma_id: 404,
                                   entry: Pageflow::DraftEntry.new(entry),
                                   chapter:)
        }.to raise_error(ActiveRecord::RecordNotFound)
      end
    end

    describe '#prepare_content_elements_for' do
      it 'returns unsaved content elements of fragment in order' do
        library_entry = create(:entry, type_name: 'scrolled', fragment_library: 'shared')
        fragment = create(:scrolled_chapter,
                          revision: library_entry.draft,
                          configuration: {'fragment' => {'kind' => 'contentElements'}})
        section = create(:section, chapter: fragment)
        create(:content_element, :text_block, section:, position: 1)
        create(:content_element, :heading, section:, position: 0,
                                           configuration: {'children' => 'Hello'})
        entry = create(:entry, type_name: 'scrolled')
        library = FragmentLibrary.new(Pageflow::DraftEntry.new(library_entry))

        content_elements = library.prepare_content_elements_for(
          fragment_perma_id: fragment.perma_id,
          entry: Pageflow::DraftEntry.new(entry)
        )

        expect(content_elements.map(&:type_name)).to eq(%w[heading textBlock])
        expect(content_elements.first.configuration).to eq('children' => 'Hello')
        expect(content_elements).to all(be_new_record)
      end

      it 'rewrites file references and uses files in entry' do
        library_entry = create(:entry, type_name: 'scrolled', fragment_library: 'shared')
        library_draft_entry = Pageflow::DraftEntry.new(library_entry)
        image_file = create(:image_file, used_in: library_entry.draft)
        fragment = create(:scrolled_chapter,
                          revision: library_entry.draft,
                          configuration: {'fragment' => {'kind' => 'contentElements'}})
        section = create(:section, chapter: fragment)
        create(:content_element,
               section:,
               type_name: 'textBlock',
               configuration: {
                 'value' => [{'type' => 'paragraph', 'children' => [
                   {'type' => 'link',
                    'href' => {'file' => {
                      'permaId' => library_draft_entry.find_file(Pageflow::ImageFile,
                                                                 image_file.id).perma_id,
                      'collectionName' => 'imageFiles'
                    }},
                    'children' => [{'text' => 'Download'}]}
                 ]}]
               })
        entry = create(:entry, type_name: 'scrolled')
        create_list(:image_file, 2, used_in: entry.draft)
        draft_entry = Pageflow::DraftEntry.new(entry)
        library = FragmentLibrary.new(library_draft_entry)

        content_elements = library.prepare_content_elements_for(
          fragment_perma_id: fragment.perma_id,
          entry: draft_entry
        )

        expect(content_elements.first.configuration
                 .dig('value', 0, 'children', 0, 'href', 'file', 'permaId'))
          .to eq(draft_entry.find_file(Pageflow::ImageFile, image_file.id).perma_id)
      end

      it 'raises not found for section fragment' do
        library_entry = create(:entry, type_name: 'scrolled', fragment_library: 'shared')
        fragment = create(:scrolled_chapter, revision: library_entry.draft)
        entry = create(:entry, type_name: 'scrolled')
        library = FragmentLibrary.new(Pageflow::DraftEntry.new(library_entry))

        expect {
          library.prepare_content_elements_for(fragment_perma_id: fragment.perma_id,
                                               entry: Pageflow::DraftEntry.new(entry))
        }.to raise_error(ActiveRecord::RecordNotFound)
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

    describe '.for_extraction' do
      it 'returns library with given id' do
        account = create(:account)
        create(:entry, type_name: 'scrolled', account:, fragment_library: 'shared')
        entry = create(:entry, type_name: 'scrolled', account:, fragment_library: 'shared')

        library = FragmentLibrary.for_extraction(account:, library_id: entry.id.to_s)

        expect(library.id).to eq(entry.id)
      end

      it 'raises not found for library of other account' do
        account = create(:account)
        entry = create(:entry, type_name: 'scrolled', fragment_library: 'shared')

        expect {
          FragmentLibrary.for_extraction(account:, library_id: entry.id.to_s)
        }.to raise_error(ActiveRecord::RecordNotFound)
      end

      it 'returns unpersisted library with given title' do
        account = create(:account)
        create(:entry, type_name: 'scrolled', account:, fragment_library: 'shared')

        library = FragmentLibrary.for_extraction(account:, new_library_title: 'Election')

        expect(library).not_to be_persisted
        expect(library.account).to eq(account)
      end

      it 'falls back to oldest shared library of account' do
        account = create(:account)
        entry = create(:entry, type_name: 'scrolled', account:, fragment_library: 'shared')

        library = FragmentLibrary.for_extraction(account:, library_id: '', new_library_title: ' ')

        expect(library.id).to eq(entry.id)
      end
    end

    describe '#extract_sections_from' do
      it 'creates library entry on first extraction' do
        account = create(:account)
        entry = create(:entry, type_name: 'scrolled', account:)
        section = create(:section, revision: entry.draft)
        library = FragmentLibrary.shared_for_account(account)

        library.extract_sections_from(entry: Pageflow::DraftEntry.new(entry), sections: [section])

        expect(library).to be_persisted
        expect(library.entry.to_model).to have_attributes(account:,
                                                          type_name: 'scrolled',
                                                          fragment_library: 'shared')
      end

      it 'copies sections into chapter with title' do
        account = create(:account)
        entry = create(:entry, type_name: 'scrolled', account:)
        chapter = create(:scrolled_chapter, revision: entry.draft)
        first_section = create(:section, chapter:, position: 0,
                                         configuration: {'layout' => 'left'})
        second_section = create(:section, chapter:, position: 1,
                                          configuration: {'layout' => 'right'})
        create(:content_element, :heading, section: second_section)
        library = FragmentLibrary.shared_for_account(account)

        library.extract_sections_from(entry: Pageflow::DraftEntry.new(entry),
                                      sections: [first_section, second_section],
                                      title: ' Intro ')

        expect(library.content.chapters.map(&:configuration)).to eq([{'title' => 'Intro'}])
        expect(library.content.sections.map(&:configuration))
          .to match([include('layout' => 'left'), include('layout' => 'right')])
        expect(library.content.content_elements.map(&:type_name)).to eq(%w[heading])
      end

      it 'omits title if blank title is given' do
        account = create(:account)
        entry = create(:entry, type_name: 'scrolled', account:)
        section = create(:section, revision: entry.draft)
        library = FragmentLibrary.shared_for_account(account)

        library.extract_sections_from(entry: Pageflow::DraftEntry.new(entry),
                                      sections: [section],
                                      title: ' ')

        expect(library.content.chapters.first.configuration).to eq({})
      end

      it 'stores stripped category in fragment configuration' do
        account = create(:account)
        entry = create(:entry, type_name: 'scrolled', account:)
        section = create(:section, revision: entry.draft)
        library = FragmentLibrary.shared_for_account(account)

        library.extract_sections_from(entry: Pageflow::DraftEntry.new(entry),
                                      sections: [section],
                                      category: ' Intros ')

        expect(library.content.chapters.first.configuration)
          .to eq('fragment' => {'category' => 'Intros'})
      end

      it 'omits category if blank category is given' do
        account = create(:account)
        entry = create(:entry, type_name: 'scrolled', account:)
        section = create(:section, revision: entry.draft)
        library = FragmentLibrary.shared_for_account(account)

        library.extract_sections_from(entry: Pageflow::DraftEntry.new(entry),
                                      sections: [section],
                                      category: ' ')

        expect(library.content.chapters.first.configuration).to eq({})
      end

      describe 'library title' do
        include_context 'fake translations'

        before do
          translation(:de, 'pageflow_scrolled.fragment_library.title', 'Geteilte Fragmente')
          translation(:en, 'pageflow_scrolled.fragment_library.title', 'Shared fragments')
        end

        it 'uses generated title in locale of entry' do
          account = create(:account)
          entry = create(:entry, type_name: 'scrolled', account:, draft_attributes: {locale: 'de'})
          section = create(:section, revision: entry.draft)
          library = FragmentLibrary.shared_for_account(account)

          library.extract_sections_from(entry: Pageflow::DraftEntry.new(entry), sections: [section])

          expect(library.entry.to_model.title).to eq('Geteilte Fragmente')
        end

        it 'falls back to English for other locales' do
          account = create(:account)
          entry = create(:entry, type_name: 'scrolled', account:, draft_attributes: {locale: 'fr'})
          section = create(:section, revision: entry.draft)
          library = FragmentLibrary.shared_for_account(account)

          library.extract_sections_from(entry: Pageflow::DraftEntry.new(entry), sections: [section])

          expect(library.entry.to_model.title).to eq('Shared fragments')
        end

        it 'uses title of new library' do
          account = create(:account)
          entry = create(:entry, type_name: 'scrolled', account:)
          section = create(:section, revision: entry.draft)
          library = FragmentLibrary.for_extraction(account:, new_library_title: ' Election ')

          library.extract_sections_from(entry: Pageflow::DraftEntry.new(entry), sections: [section])

          expect(library.entry.to_model).to have_attributes(title: 'Election',
                                                            fragment_library: 'shared')
        end
      end
    end

    describe '#extract_content_elements_from' do
      it 'creates library entry on first extraction' do
        account = create(:account)
        entry = create(:entry, type_name: 'scrolled', account:)
        content_element = create(:content_element, revision: entry.draft)
        library = FragmentLibrary.shared_for_account(account)

        library.extract_content_elements_from(entry: Pageflow::DraftEntry.new(entry),
                                              content_elements: [content_element])

        expect(library).to be_persisted
        expect(library.entry.to_model).to have_attributes(account:,
                                                          fragment_library: 'shared')
      end

      it 'creates chapter marked as content elements fragment' do
        account = create(:account)
        entry = create(:entry, type_name: 'scrolled', account:)
        content_element = create(:content_element, revision: entry.draft)
        library = FragmentLibrary.shared_for_account(account)

        library.extract_content_elements_from(entry: Pageflow::DraftEntry.new(entry),
                                              content_elements: [content_element],
                                              title: ' Pull quote ')

        expect(library.content.chapters.map(&:configuration))
          .to match([{'title' => 'Pull quote', 'fragment' => {'kind' => 'contentElements'}}])
      end

      it 'omits title if blank title is given' do
        account = create(:account)
        entry = create(:entry, type_name: 'scrolled', account:)
        content_element = create(:content_element, revision: entry.draft)
        library = FragmentLibrary.shared_for_account(account)

        library.extract_content_elements_from(entry: Pageflow::DraftEntry.new(entry),
                                              content_elements: [content_element],
                                              title: ' ')

        expect(library.content.chapters.first.configuration).not_to have_key('title')
      end

      it 'stores stripped category next to kind' do
        account = create(:account)
        entry = create(:entry, type_name: 'scrolled', account:)
        content_element = create(:content_element, revision: entry.draft)
        library = FragmentLibrary.shared_for_account(account)

        library.extract_content_elements_from(entry: Pageflow::DraftEntry.new(entry),
                                              content_elements: [content_element],
                                              category: ' Quotes ')

        expect(library.content.chapters.first.configuration['fragment'])
          .to eq('kind' => 'contentElements', 'category' => 'Quotes')
      end

      it 'omits category if blank category is given' do
        account = create(:account)
        entry = create(:entry, type_name: 'scrolled', account:)
        content_element = create(:content_element, revision: entry.draft)
        library = FragmentLibrary.shared_for_account(account)

        library.extract_content_elements_from(entry: Pageflow::DraftEntry.new(entry),
                                              content_elements: [content_element],
                                              category: '')

        expect(library.content.chapters.first.configuration['fragment'])
          .to eq('kind' => 'contentElements')
      end

      it 'copies content elements into single section' do
        account = create(:account)
        entry = create(:entry, type_name: 'scrolled', account:)
        section = create(:section, revision: entry.draft)
        heading = create(:content_element, :heading, section:, position: 0)
        text_block = create(:content_element, :text_block, section:, position: 1)
        library = FragmentLibrary.shared_for_account(account)

        library.extract_content_elements_from(entry: Pageflow::DraftEntry.new(entry),
                                              content_elements: [heading, text_block])

        expect(library.content.sections.size).to eq(1)
        expect(library.content.content_elements.map(&:type_name))
          .to eq(%w[heading textBlock])
        expect(section.content_elements.reload).to eq([heading, text_block])
      end

      it 'appends fragment after existing fragments' do
        account = create(:account)
        library_entry = create(:entry, type_name: 'scrolled', account:,
                                       fragment_library: 'shared')
        create(:scrolled_chapter, revision: library_entry.draft, position: 0,
                                  configuration: {'title' => 'Intro'})
        entry = create(:entry, type_name: 'scrolled', account:)
        content_element = create(:content_element, revision: entry.draft)
        library = FragmentLibrary.shared_for_account(account)

        library.extract_content_elements_from(entry: Pageflow::DraftEntry.new(entry),
                                              content_elements: [content_element],
                                              title: 'Quote')

        expect(library.content.chapters.map { |chapter| chapter.configuration['title'] })
          .to eq(%w[Intro Quote])
      end
    end
  end
end
