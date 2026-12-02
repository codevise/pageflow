require 'spec_helper'

module PageflowScrolled
  RSpec.describe SectionsFragment do
    describe '#copy_from' do
      it 'copies sections with content elements into fragment chapter' do
        entry = create(:entry, type_name: 'scrolled')
        chapter = create(:scrolled_chapter, revision: entry.draft)
        first_section = create(:section, chapter:, position: 0,
                                         configuration: {'layout' => 'left'})
        second_section = create(:section, chapter:, position: 1,
                                          configuration: {'layout' => 'right'})
        create(:content_element, :heading, section: second_section)
        library_entry = create(:entry, type_name: 'scrolled', fragment_library: 'shared')
        library = FragmentLibrary.new(Pageflow::DraftEntry.new(library_entry))
        fragment = SectionsFragment.create(library, title: 'Intro', category: nil)

        fragment.copy_from(entry: Pageflow::DraftEntry.new(entry),
                           sections: [first_section, second_section])

        expect(fragment.chapter.sections.map(&:configuration))
          .to match([include('layout' => 'left'), include('layout' => 'right')])
        expect(library.content.content_elements.map(&:type_name)).to eq(%w[heading])
      end
    end
  end
end
