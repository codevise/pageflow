require 'spec_helper'

module PageflowScrolled
  RSpec.describe ContentElementsFragment do
    describe '#copy_from' do
      it 'copies content elements into single section of fragment chapter' do
        entry = create(:entry, type_name: 'scrolled')
        section = create(:section, revision: entry.draft)
        heading = create(:content_element, :heading, section:, position: 0)
        text_block = create(:content_element, :text_block, section:, position: 1)
        library_entry = create(:entry, type_name: 'scrolled', fragment_library: 'shared')
        library = FragmentLibrary.new(Pageflow::DraftEntry.new(library_entry))
        fragment = ContentElementsFragment.create(library, title: 'Quote', category: nil)

        fragment.copy_from(entry: Pageflow::DraftEntry.new(entry),
                           content_elements: [heading, text_block])

        expect(fragment.chapter.sections.size).to eq(1)
        expect(library.content.content_elements.map(&:type_name)).to eq(%w[heading textBlock])
        expect(section.content_elements.reload).to eq([heading, text_block])
      end
    end

    describe '#prepare_for' do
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

        content_elements = library.content_elements_fragments.find(fragment.perma_id)
                                  .prepare_for(entry: Pageflow::DraftEntry.new(entry))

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

        content_elements = library.content_elements_fragments.find(fragment.perma_id)
                                  .prepare_for(entry: draft_entry)

        expect(content_elements.first.configuration
                 .dig('value', 0, 'children', 0, 'href', 'file', 'permaId'))
          .to eq(draft_entry.find_file(Pageflow::ImageFile, image_file.id).perma_id)
      end
    end
  end
end
