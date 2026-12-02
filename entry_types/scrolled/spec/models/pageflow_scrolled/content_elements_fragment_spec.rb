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
  end
end
