require 'spec_helper'
require 'pageflow/editor_controller_test_helper'

module PageflowScrolled
  RSpec.describe Editor::FragmentLibrariesController, type: :controller do
    render_views
    include Pageflow::EditorControllerTestHelper

    routes { PageflowScrolled::Engine.routes }

    describe '#index' do
      it 'requires authentication' do
        entry = create(:entry, type_name: 'scrolled')

        get(:index, params: {entry_type: 'scrolled', entry_id: entry}, format: 'json')

        expect(response.status).to eq(401)
      end

      it 'lists entries marked as fragment library' do
        user = create(:user)
        account = create(:account, with_previewer: user)
        entry = create(:entry, type_name: 'scrolled', account:, with_editor: user,
                               with_feature: 'fragments')
        create(:entry, :fragment_library, type_name: 'scrolled', account:, title: 'Templates',
                                          assigned_to: entry)

        sign_in_and_lock(entry, user)
        get(:index, params: {entry_type: 'scrolled', entry_id: entry}, format: 'json')

        expect(response.body).to include_json([{title: 'Templates'}])
      end

      it 'skips entries that are not marked as fragment library' do
        user = create(:user)
        account = create(:account, with_previewer: user)
        entry = create(:entry, type_name: 'scrolled', account:, with_editor: user,
                               with_feature: 'fragments')
        create(:entry, type_name: 'scrolled', account:, title: 'Some other story')

        sign_in_and_lock(entry, user)
        get(:index, params: {entry_type: 'scrolled', entry_id: entry}, format: 'json')

        expect(persisted_library_ids).to be_empty
      end

      it 'skips libraries the user may not use files of' do
        user = create(:user)
        account = create(:account, with_previewer: user)
        entry = create(:entry, type_name: 'scrolled', account:, with_editor: user,
                               with_feature: 'fragments')
        create(:entry, type_name: 'scrolled', account: create(:account),
                       title: 'Templates', fragment_library: 'shared')

        sign_in_and_lock(entry, user)
        get(:index, params: {entry_type: 'scrolled', entry_id: entry}, format: 'json')

        expect(persisted_library_ids).to be_empty
      end

      it 'skips libraries of other accounts' do
        user = create(:user)
        account = create(:account, with_previewer: user)
        entry = create(:entry, type_name: 'scrolled', account:, with_editor: user,
                               with_feature: 'fragments')
        create(:entry, type_name: 'scrolled', account: create(:account, with_previewer: user),
                       fragment_library: 'shared')

        sign_in_and_lock(entry, user)
        get(:index, params: {entry_type: 'scrolled', entry_id: entry}, format: 'json')

        expect(persisted_library_ids).to be_empty
      end

      it 'includes unpersisted library if account has no library yet' do
        user = create(:user)
        account = create(:account, with_publisher: user)
        entry = create(:entry, type_name: 'scrolled', account:, with_feature: 'fragments',
                               draft_attributes: {locale: 'en'})

        sign_in_and_lock(entry, user)
        get(:index, params: {entry_type: 'scrolled', entry_id: entry}, format: 'json')

        expect(JSON.parse(response.body))
          .to match([include('id' => nil,
                             'title' => 'Shared fragments',
                             'canUpdate' => true,
                             'collections' => include('chapters' => [],
                                                      'sections' => [],
                                                      'contentElements' => []))])
      end

      it 'does not allow account editors to update unpersisted library' do
        user = create(:user)
        account = create(:account, with_editor: user)
        entry = create(:entry, type_name: 'scrolled', account:, with_feature: 'fragments')

        sign_in_and_lock(entry, user)
        get(:index, params: {entry_type: 'scrolled', entry_id: entry}, format: 'json')

        expect(JSON.parse(response.body))
          .to match([include('id' => nil, 'canUpdate' => false)])
      end

      it 'does not include unpersisted library if account has library' do
        user = create(:user)
        account = create(:account, with_editor: user)
        entry = create(:entry, type_name: 'scrolled', account:, with_feature: 'fragments')
        create(:entry, :fragment_library, type_name: 'scrolled', account:)

        sign_in_and_lock(entry, user)
        get(:index, params: {entry_type: 'scrolled', entry_id: entry}, format: 'json')

        expect(JSON.parse(response.body)).to eq([])
      end

      it 'skips libraries not assigned to entry' do
        user = create(:user)
        account = create(:account, with_previewer: user)
        entry = create(:entry, type_name: 'scrolled', account:, with_editor: user,
                               with_feature: 'fragments')
        create(:entry, :fragment_library, type_name: 'scrolled', account:, title: 'Assigned',
                                          assigned_to: entry)
        create(:entry, :fragment_library, type_name: 'scrolled', account:, title: 'Not assigned')

        sign_in_and_lock(entry, user)
        get(:index, params: {entry_type: 'scrolled', entry_id: entry}, format: 'json')

        expect(JSON.parse(response.body).pluck('title')).to eq(%w[Assigned])
      end

      it 'includes whether user may add fragments to library' do
        user = create(:user)
        account = create(:account, with_previewer: user)
        entry = create(:entry, type_name: 'scrolled', account:, with_editor: user,
                               with_feature: 'fragments')
        create(:entry, :fragment_library,
               type_name: 'scrolled',
               account:,
               title: 'Editable',
               with_editor: user,
               assigned_to: entry)
        create(:entry, :fragment_library, type_name: 'scrolled', account:, title: 'Read only',
                                          assigned_to: entry)

        sign_in_and_lock(entry, user)
        get(:index, params: {entry_type: 'scrolled', entry_id: entry}, format: 'json')

        expect(response.body).to include_json([{title: 'Editable', canUpdate: true},
                                               {title: 'Read only', canUpdate: false}])
      end

      it 'responds with not found if fragments feature is disabled' do
        user = create(:user)
        account = create(:account, with_previewer: user)
        entry = create(:entry, type_name: 'scrolled', account:, with_editor: user)
        create(:entry, type_name: 'scrolled', account:, fragment_library: 'shared')

        sign_in_and_lock(entry, user)
        get(:index, params: {entry_type: 'scrolled', entry_id: entry}, format: 'json')

        expect(response.status).to eq(404)
      end

      it 'includes chapters, sections and content elements of library' do
        user = create(:user)
        account = create(:account, with_previewer: user)
        entry = create(:entry, type_name: 'scrolled', account:, with_editor: user,
                               with_feature: 'fragments')
        library = create(:entry, :fragment_library, type_name: 'scrolled', account:,
                                                    assigned_to: entry)
        chapter = create(:scrolled_chapter,
                         revision: library.draft,
                         configuration: {'title' => 'Intro', 'kind' => 'intro'})
        section = create(:section, chapter:)
        create(:content_element, :heading, section:)

        sign_in_and_lock(entry, user)
        get(:index, params: {entry_type: 'scrolled', entry_id: entry}, format: 'json')

        expect(response.body).to include_json([{
                                                collections: {
                                                  chapters: [{permaId: chapter.perma_id,
                                                              chapterSlug: 'intro',
                                                              configuration: {title: 'Intro',
                                                                              kind: 'intro'}}],
                                                  sections: [{permaId: section.perma_id}],
                                                  contentElements: [{typeName: 'heading'}]
                                                }
                                              }])
      end

      it 'includes entries linked from library' do
        user = create(:user)
        account = create(:account, with_previewer: user)
        entry = create(:entry, type_name: 'scrolled', account:, with_editor: user,
                               with_feature: 'fragments')
        library = create(:entry, :fragment_library, type_name: 'scrolled', account:,
                                                    assigned_to: entry)
        linked_entry = create(:entry, type_name: 'scrolled', account:, title: 'Linked story')
        create(:content_element,
               revision: library.draft,
               configuration: {
                 value: [{
                   type: 'link',
                   href: {entry: linked_entry.id,
                          signature: EntryLinkSignature.generate(linked_entry.id)},
                   children: [{text: 'x'}]
                 }]
               })

        sign_in_and_lock(entry, user)
        get(:index, params: {entry_type: 'scrolled', entry_id: entry}, format: 'json')

        expect(response.body)
          .to include_json([{
                             collections: {
                               linkedEntries: [{
                                 id: linked_entry.id,
                                 url: 'http://test.host/linked-story',
                                 previewUrl: '/admin/entries/linked-story/preview'
                               }]
                             }
                           }])
      end

      it 'includes files of library' do
        user = create(:user)
        account = create(:account, with_previewer: user)
        entry = create(:entry, type_name: 'scrolled', account:, with_editor: user,
                               with_feature: 'fragments')
        library = create(:entry, :fragment_library, type_name: 'scrolled', account:,
                                                    assigned_to: entry)
        image_file = create(:image_file, used_in: library.draft)

        sign_in_and_lock(entry, user)
        get(:index, params: {entry_type: 'scrolled', entry_id: entry}, format: 'json')

        expect(response.body)
          .to include_json([{collections: {imageFiles: [{id: image_file.id}]}}])
      end
    end

    def persisted_library_ids
      JSON.parse(response.body).pluck('id').compact
    end

    def sign_in_and_lock(entry, user)
      sign_in(user, scope: :user)
      acquire_edit_lock(user, entry)
    end
  end
end
