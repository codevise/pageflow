require 'spec_helper'
require 'pageflow/editor_controller_test_helper'

module PageflowScrolled
  RSpec.describe Editor::FragmentsController, type: :controller do
    include Pageflow::EditorControllerTestHelper

    routes { PageflowScrolled::Engine.routes }

    describe '#update' do
      it 'requires authentication' do
        entry = create(:entry, type_name: 'scrolled', with_feature: 'fragments')
        library = create(:entry, type_name: 'scrolled', fragment_library: 'shared')
        fragment = create(:scrolled_chapter, revision: library.draft)

        patch_fragment(entry:, library:, fragment:, title: 'Opener')

        expect(response.status).to eq(401)
      end

      it 'updates title and category of fragment' do
        user = create(:user)
        account = create(:account, with_editor: user)
        entry = create(:entry, type_name: 'scrolled', account:, with_feature: 'fragments')
        library = create(:entry, :fragment_library, type_name: 'scrolled', account:,
                                                    assigned_to: entry)
        fragment = create(:scrolled_chapter, revision: library.draft,
                                             configuration: {'title' => 'Intro'})

        sign_in_and_lock(entry, user)
        patch_fragment(entry:, library:, fragment:, title: 'Opener', category: 'Openers')

        expect(response.status).to eq(204)
        expect(fragment.reload.configuration)
          .to eq('title' => 'Opener', 'fragment' => {'category' => 'Openers'})
      end

      it 'keeps title if only category is given' do
        user = create(:user)
        account = create(:account, with_editor: user)
        entry = create(:entry, type_name: 'scrolled', account:, with_feature: 'fragments')
        library = create(:entry, :fragment_library, type_name: 'scrolled', account:,
                                                    assigned_to: entry)
        fragment = create(:scrolled_chapter, revision: library.draft,
                                             configuration: {'title' => 'Intro'})

        sign_in_and_lock(entry, user)
        patch_fragment(entry:, library:, fragment:, category: 'Intros')

        expect(fragment.reload.configuration)
          .to eq('title' => 'Intro', 'fragment' => {'category' => 'Intros'})
      end

      it 'lets user with editor role on library update fragment' do
        user = create(:user)
        account = create(:account, with_previewer: user)
        entry = create(:entry, type_name: 'scrolled', account:, with_editor: user,
                               with_feature: 'fragments')
        library = create(:entry, :fragment_library,
                         type_name: 'scrolled',
                         account:,
                         with_editor: user,
                         assigned_to: entry)
        fragment = create(:scrolled_chapter, revision: library.draft)

        sign_in_and_lock(entry, user)
        patch_fragment(entry:, library:, fragment:, title: 'Opener')

        expect(response.status).to eq(204)
        expect(fragment.reload.configuration).to eq('title' => 'Opener')
      end

      it 'does not let user who may not edit library update fragment' do
        user = create(:user)
        account = create(:account, with_previewer: user)
        entry = create(:entry, type_name: 'scrolled', account:, with_editor: user,
                               with_feature: 'fragments')
        library = create(:entry, :fragment_library,
                         type_name: 'scrolled',
                         account:,
                         with_previewer: user,
                         assigned_to: entry)
        fragment = create(:scrolled_chapter, revision: library.draft,
                                             configuration: {'title' => 'Intro'})

        sign_in_and_lock(entry, user)
        patch_fragment(entry:, library:, fragment:, title: 'Opener')

        expect(response.status).to eq(403)
        expect(fragment.reload.configuration).to eq('title' => 'Intro')
      end

      it 'responds with not found for library not assigned to entry' do
        user = create(:user)
        account = create(:account, with_editor: user)
        entry = create(:entry, type_name: 'scrolled', account:, with_feature: 'fragments')
        library = create(:entry, :fragment_library, type_name: 'scrolled', account:)
        fragment = create(:scrolled_chapter, revision: library.draft,
                                             configuration: {'title' => 'Intro'})

        sign_in_and_lock(entry, user)
        patch_fragment(entry:, library:, fragment:, title: 'Opener')

        expect(response.status).to eq(404)
        expect(fragment.reload.configuration).to eq('title' => 'Intro')
      end

      it 'responds with not found for library of other account' do
        user = create(:user)
        account = create(:account, with_editor: user)
        entry = create(:entry, type_name: 'scrolled', account:, with_feature: 'fragments')
        library = create(:entry, type_name: 'scrolled', fragment_library: 'shared',
                                 with_editor: user)
        fragment = create(:scrolled_chapter, revision: library.draft,
                                             configuration: {'title' => 'Intro'})

        sign_in_and_lock(entry, user)
        patch_fragment(entry:, library:, fragment:, title: 'Opener')

        expect(response.status).to eq(404)
        expect(fragment.reload.configuration).to eq('title' => 'Intro')
      end

      it 'responds with not found for entry that is not a library' do
        user = create(:user)
        account = create(:account, with_editor: user)
        entry = create(:entry, type_name: 'scrolled', account:, with_feature: 'fragments')
        other_entry = create(:entry, type_name: 'scrolled', account:)
        chapter = create(:scrolled_chapter, revision: other_entry.draft,
                                            configuration: {'title' => 'Intro'})

        sign_in_and_lock(entry, user)
        patch_fragment(entry:, library: other_entry, fragment: chapter, title: 'Opener')

        expect(response.status).to eq(404)
        expect(chapter.reload.configuration).to eq('title' => 'Intro')
      end

      it 'responds with not found for unknown fragment' do
        user = create(:user)
        account = create(:account, with_editor: user)
        entry = create(:entry, type_name: 'scrolled', account:, with_feature: 'fragments')
        library = create(:entry, :fragment_library, type_name: 'scrolled', account:,
                                                    assigned_to: entry)
        chapter = create(:scrolled_chapter, revision: entry.draft)

        sign_in_and_lock(entry, user)
        patch_fragment(entry:, library:, fragment: chapter, title: 'Opener')

        expect(response.status).to eq(404)
      end

      it 'responds with not found if fragments feature is disabled' do
        user = create(:user)
        account = create(:account, with_editor: user)
        entry = create(:entry, type_name: 'scrolled', account:)
        library = create(:entry, :fragment_library, type_name: 'scrolled', account:,
                                                    assigned_to: entry)
        fragment = create(:scrolled_chapter, revision: library.draft,
                                             configuration: {'title' => 'Intro'})

        sign_in_and_lock(entry, user)
        patch_fragment(entry:, library:, fragment:, title: 'Opener')

        expect(response.status).to eq(404)
        expect(fragment.reload.configuration).to eq('title' => 'Intro')
      end
    end

    def patch_fragment(entry:, library:, fragment:, **params)
      patch(:update,
            params: {
              entry_type: 'scrolled',
              entry_id: entry,
              fragment_library_id: library.id,
              id: fragment.perma_id,
              **params
            }, format: 'json')
    end

    def sign_in_and_lock(entry, user)
      sign_in(user, scope: :user)
      acquire_edit_lock(user, entry)
    end
  end
end
