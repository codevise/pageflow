require 'spec_helper'

module PageflowScrolled
  RSpec.describe Fragment do
    describe '#update' do
      it 'updates title and category of fragment chapter' do
        chapter = create_fragment_chapter(configuration: {'title' => 'Intro',
                                                          'fragment' => {'category' => 'Intros'}})

        fragment_of(chapter).update(title: 'Opener', category: 'Openers')

        expect(chapter.reload.configuration)
          .to eq('title' => 'Opener', 'fragment' => {'category' => 'Openers'})
      end

      it 'strips title and category' do
        chapter = create_fragment_chapter

        fragment_of(chapter).update(title: ' Opener ', category: ' Openers ')

        expect(chapter.reload.configuration)
          .to eq('title' => 'Opener', 'fragment' => {'category' => 'Openers'})
      end

      it 'removes blank title and category' do
        chapter = create_fragment_chapter(configuration: {'title' => 'Intro',
                                                          'fragment' => {'category' => 'Intros'}})

        fragment_of(chapter).update(title: ' ', category: '')

        expect(chapter.reload.configuration).to eq({})
      end

      it 'keeps kind of fragment' do
        chapter = create_fragment_chapter(
          configuration: {'fragment' => {'kind' => 'contentElements'}}
        )

        fragment_of(chapter).update(title: 'Quote', category: 'Quotes')

        expect(chapter.reload.configuration)
          .to eq('title' => 'Quote',
                 'fragment' => {'kind' => 'contentElements', 'category' => 'Quotes'})
      end

      it 'keeps category if only title is given' do
        chapter = create_fragment_chapter(configuration: {'title' => 'Intro',
                                                          'fragment' => {'category' => 'Intros'}})

        fragment_of(chapter).update(title: 'Opener')

        expect(chapter.reload.configuration)
          .to eq('title' => 'Opener', 'fragment' => {'category' => 'Intros'})
      end

      it 'keeps title if only category is given' do
        chapter = create_fragment_chapter(configuration: {'title' => 'Intro',
                                                          'fragment' => {'category' => 'Intros'}})

        fragment_of(chapter).update(category: 'Openers')

        expect(chapter.reload.configuration)
          .to eq('title' => 'Intro', 'fragment' => {'category' => 'Openers'})
      end

      it 'keeps other chapter configuration' do
        chapter = create_fragment_chapter(configuration: {'summary' => 'Some text'})

        fragment_of(chapter).update(title: 'Intro', category: nil)

        expect(chapter.reload.configuration).to eq('summary' => 'Some text', 'title' => 'Intro')
      end

      def create_fragment_chapter(configuration: {})
        @library_entry = create(:entry, type_name: 'scrolled', fragment_library: 'shared')
        create(:scrolled_chapter, revision: @library_entry.draft, configuration:)
      end

      def fragment_of(chapter)
        FragmentLibrary.new(Pageflow::DraftEntry.new(@library_entry))
                       .fragments.find(chapter.perma_id)
      end
    end
  end
end
