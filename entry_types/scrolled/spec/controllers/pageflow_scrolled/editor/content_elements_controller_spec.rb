require 'spec_helper'
require 'pageflow/editor_controller_test_helper'

module PageflowScrolled
  RSpec.describe Editor::ContentElementsController, type: :controller do
    render_views
    include Pageflow::EditorControllerTestHelper

    routes { PageflowScrolled::Engine.routes }

    describe '#batch' do
      it 'requires authentication' do
        entry = create(:entry, type_name: 'scrolled')
        section = create(:section, revision: entry.draft)

        post(:batch,
             params: {
               entry_type: 'scrolled',
               entry_id: entry.id,
               section_id: section.id,
               content_elements: []
             }, format: 'json', as: :json)

        expect(response.status).to eq(401)
      end

      it 'allows ordering content elements referenced by id' do
        entry = create(:entry, type_name: 'scrolled')
        section = create(:section, revision: entry.draft)
        content_elements = create_list(:content_element, 2, section:)

        authorize_for_editor_controller(entry)
        post(:batch,
             params: {
               entry_type: 'scrolled',
               entry_id: entry.id,
               section_id: section.id,
               content_elements: [
                 {id: content_elements.first.id},
                 {id: content_elements.last.id}
               ]
             }, format: 'json', as: :json)

        expect(content_elements.first.reload.position).to eq(0)
        expect(content_elements.last.reload.position).to eq(1)
      end

      it 'allows moving content elements to different section' do
        entry = create(:entry, type_name: 'scrolled')
        section = create(:section, revision: entry.draft)
        other_section = create(:section, revision: entry.draft)
        content_element = create(:content_element, :text_block, section:)

        authorize_for_editor_controller(entry)
        post(:batch,
             params: {
               entry_type: 'scrolled',
               entry_id: entry.id,
               section_id: other_section,
               content_elements: [
                 {id: content_element.id}
               ]
             }, format: 'json', as: :json)

        expect(content_element.reload.section).to eq(other_section)
      end

      it 'does not allow moving content elements to different entry' do
        entry = create(:entry, type_name: 'scrolled')
        section = create(:section, revision: entry.draft)
        other_entry = create(:entry, type_name: 'scrolled')
        other_section = create(:section, revision: other_entry.draft)
        content_element = create(:content_element, section:)

        authorize_for_editor_controller(entry)
        post(:batch,
             params: {
               entry_type: 'scrolled',
               entry_id: entry.id,
               section_id: other_section,
               content_elements: [
                 {id: content_element.id}
               ]
             }, format: 'json', as: :json)

        expect(response.status).to eq(404)
      end

      it 'allows setting content element configuration hashes' do
        entry = create(:entry, type_name: 'scrolled')
        section = create(:section, revision: entry.draft)
        content_element = create(:content_element, section:)

        authorize_for_editor_controller(entry)
        post(:batch,
             params: {
               entry_type: 'scrolled',
               entry_id: entry.id,
               section_id: section.id,
               content_elements: [
                 {id: content_element.id, configuration: {some: 'value'}}
               ]
             }, format: 'json', as: :json)

        expect(content_element.reload.configuration).to eq('some' => 'value')
      end

      it 'does not change configuration hash if not passed' do
        entry = create(:entry, type_name: 'scrolled')
        section = create(:section, revision: entry.draft)
        content_element = create(:content_element,
                                 section:,
                                 configuration: {some: 'value'})

        authorize_for_editor_controller(entry)
        post(:batch,
             params: {
               entry_type: 'scrolled',
               entry_id: entry.id,
               section_id: section.id,
               content_elements: [
                 {id: content_element.id}
               ]
             }, format: 'json', as: :json)

        expect(content_element.reload.configuration).to eq('some' => 'value')
      end

      it 'allows creating content elements' do
        entry = create(:entry, type_name: 'scrolled')
        section = create(:section, revision: entry.draft)

        authorize_for_editor_controller(entry)
        post(:batch,
             params: {
               entry_type: 'scrolled',
               entry_id: entry.id,
               section_id: section.id,
               content_elements: [
                 {typeName: 'textBlock', configuration: {some: 'value'}}
               ]
             }, format: 'json', as: :json)

        expect(section.content_elements.first)
          .to have_attributes(type_name: 'textBlock',
                              configuration: {'some' => 'value'})
      end

      it 'deletes content elements marked by _delete flag' do
        entry = create(:entry, type_name: 'scrolled')
        section = create(:section, revision: entry.draft)
        content_elements = create_list(:content_element, 2, section:)

        authorize_for_editor_controller(entry)
        post(:batch,
             params: {
               entry_type: 'scrolled',
               entry_id: entry.id,
               section_id: section.id,
               content_elements: [
                 {id: content_elements.first.id, _delete: true},
                 {id: content_elements.last.id}
               ]
             }, format: 'json', as: :json)

        expect(section.content_elements.map(&:id)).to eq([content_elements.last.id])
      end

      it 'moves content elements marked by _trash flag to the trash' do
        entry = create(:entry, type_name: 'scrolled')
        section = create(:section, revision: entry.draft)
        kept, trashed, merged = create_list(:content_element, 3, section:)

        authorize_for_editor_controller(entry)
        post(:batch,
             params: {
               entry_type: 'scrolled',
               entry_id: entry.id,
               section_id: section.id,
               content_elements: [
                 {id: kept.id},
                 {id: trashed.id, _delete: true, _trash: true},
                 {id: merged.id, _delete: true}
               ]
             }, format: 'json', as: :json)

        expect(section.reload.content_elements).to eq([kept])
        expect(trashed.reload.section.chapter.configuration['trash'])
          .to include('kind' => 'contentElements',
                      'originPermaId' => section.perma_id,
                      'originPosition' => 1)
        expect(ContentElement.exists?(merged.id)).to eq(false)
      end

      it 'does not trash content elements of other sections' do
        entry = create(:entry, type_name: 'scrolled')
        section = create(:section, revision: entry.draft)
        other_section = create(:section, revision: entry.draft)
        content_element = create(:content_element, section: other_section)

        authorize_for_editor_controller(entry)
        post(:batch,
             params: {
               entry_type: 'scrolled',
               entry_id: entry.id,
               section_id: section.id,
               content_elements: [
                 {id: content_element.id, _delete: true, _trash: true}
               ]
             }, format: 'json', as: :json)

        expect(response.status).to eq(404)
        expect(content_element.reload.section).to eq(other_section)
      end

      it 'records number of remaining preceding elements as origin position' do
        entry = create(:entry, type_name: 'scrolled')
        section = create(:section, revision: entry.draft)
        merged = create(:content_element, section:, position: 0)
        kept = create(:content_element, section:, position: 1)
        trashed = create(:content_element, section:, position: 5)

        authorize_for_editor_controller(entry)
        post(:batch,
             params: {
               entry_type: 'scrolled',
               entry_id: entry.id,
               section_id: section.id,
               content_elements: [
                 {id: kept.id},
                 {id: merged.id, _delete: true},
                 {id: trashed.id, _delete: true, _trash: true}
               ]
             }, format: 'json', as: :json)

        expect(trashed.reload.section.chapter.configuration['trash'])
          .to include('originPosition' => 1)
      end

      it 'responds with array of objects containging content element ids and perma ids' do
        entry = create(:entry, type_name: 'scrolled')
        section = create(:section, revision: entry.draft)

        authorize_for_editor_controller(entry)
        post(:batch,
             params: {
               entry_type: 'scrolled',
               entry_id: entry.id,
               section_id: section.id,
               content_elements: [
                 {typeName: 'textBlock', configuration: {some: 'value'}}
               ]
             }, format: 'json', as: :json)

        expect(response.body).to include_json([
                                                {
                                                  id: section.content_elements.first.id,
                                                  permaId: section.content_elements.first.perma_id
                                                }
                                              ])
      end

      it 'does not create content elements if id is unknown' do
        entry = create(:entry, type_name: 'scrolled')
        section = create(:section, revision: entry.draft)

        authorize_for_editor_controller(entry)
        post(:batch,
             params: {
               entry_type: 'scrolled',
               entry_id: entry.id,
               section_id: section.id,
               content_elements: [
                 {id: 42, configuration: {some: 'value'}}
               ]
             }, format: 'json', as: :json)

        expect(response.status).to eq(404)
      end

      it 'rolls back other changes if one id is unknown' do
        entry = create(:entry, type_name: 'scrolled')
        section = create(:section, revision: entry.draft)
        unknown_id = create(:content_element, section:).destroy.id

        authorize_for_editor_controller(entry)
        post(:batch,
             params: {
               entry_type: 'scrolled',
               entry_id: entry.id,
               section_id: section.id,
               content_elements: [
                 {typeName: 'textBlock', configuration: {some: 'value'}},
                 {id: unknown_id, configuration: {other: 'value'}}
               ]
             }, format: 'json', as: :json)

        expect(section.content_elements.count).to eq(0)
      end

      it 'allows performing a mix of update, create and delete operations' do
        entry = create(:entry, type_name: 'scrolled')
        section = create(:section, revision: entry.draft)
        content_elements = create_list(:content_element,
                                       3,
                                       section:,
                                       configuration: {some: 'value'})

        authorize_for_editor_controller(entry)
        post(:batch,
             params: {
               entry_type: 'scrolled',
               entry_id: entry.id,
               section_id: section.id,
               content_elements: [
                 {id: content_elements.first.id, configuration: {new: 'value'}},
                 {typeName: 'textBlock', configuration: {other: 'value'}},
                 {id: content_elements.second.id, _delete: true},
                 {id: content_elements.third.id}
               ]
             }, format: 'json', as: :json)

        expect(section.content_elements)
          .to match([
                      an_object_having_attributes(id: content_elements.first.id,
                                                  configuration: {'new' => 'value'}),
                      an_object_having_attributes(type_name: 'textBlock',
                                                  configuration: {'other' => 'value'}),
                      an_object_having_attributes(id: content_elements.third.id,
                                                  configuration: {'some' => 'value'})
                    ])
        expect(response.body).to include_json([
                                                {
                                                  id: section.content_elements.first.id,
                                                  permaId: section.content_elements.first.perma_id
                                                },
                                                {
                                                  id: section.content_elements.second.id,
                                                  permaId: section.content_elements.second.perma_id
                                                },
                                                {
                                                  id: section.content_elements.third.id,
                                                  permaId: section.content_elements.third.perma_id
                                                }
                                              ])
      end

      it 'migrates comment threads to newly created content element ' \
         'before applying subject_range updates' do
        entry = create(:entry, type_name: 'scrolled')
        section = create(:section, revision: entry.draft)
        original_element = create(:content_element, :text_block, section:)
        thread = create(:comment_thread,
                        revision: entry.draft,
                        subject_type: 'ContentElement',
                        subject_id: original_element.perma_id,
                        subject_range: {'anchor' => {'path' => [0, 0], 'offset' => 0},
                                        'focus' => {'path' => [0, 0], 'offset' => 5}})

        authorize_for_editor_controller(entry)
        post(:batch,
             params: {
               entry_type: 'scrolled',
               entry_id: entry.id,
               section_id: section.id,
               content_elements: [
                 {id: original_element.id, configuration: {children: 'before'}},
                 {typeName: 'textBlock',
                  configuration: {children: 'after'},
                  migrate_comment_threads: [thread.id]}
               ],
               comment_thread_subject_ranges: {
                 thread.id.to_s => {anchor: {path: [0, 0], offset: 2},
                                    focus: {path: [0, 0], offset: 4}}
               }
             }, format: 'json', as: :json)

        new_element = section.content_elements.find_by(configuration: {'children' => 'after'})

        expect(thread.reload).to have_attributes(
          subject_id: new_element.perma_id,
          subject_range: {'anchor' => {'path' => [0, 0], 'offset' => 2},
                          'focus' => {'path' => [0, 0], 'offset' => 4}}
        )
      end

      it 'migrates threads onto an existing content element ' \
         'when the batch references a merge survivor' do
        entry = create(:entry, type_name: 'scrolled')
        section = create(:section, revision: entry.draft)
        survivor = create(:content_element, :text_block, section:)
        removed = create(:content_element, :text_block, section:)
        thread = create(:comment_thread,
                        revision: entry.draft,
                        subject_type: 'ContentElement',
                        subject_id: removed.perma_id,
                        subject_range: {'anchor' => {'path' => [0, 0], 'offset' => 0},
                                        'focus' => {'path' => [0, 0], 'offset' => 5}})

        authorize_for_editor_controller(entry)
        post(:batch,
             params: {
               entry_type: 'scrolled',
               entry_id: entry.id,
               section_id: section.id,
               content_elements: [
                 {id: survivor.id,
                  configuration: {children: 'merged'},
                  migrate_comment_threads: [thread.id]},
                 {id: removed.id, _delete: true}
               ]
             }, format: 'json', as: :json)

        expect(thread.reload.subject_id).to eq(survivor.perma_id)
      end

      it 'does not migrate threads from a different entry' do
        entry = create(:entry, type_name: 'scrolled')
        section = create(:section, revision: entry.draft)
        other_entry = create(:entry, type_name: 'scrolled')
        foreign_thread = create(:comment_thread,
                                revision: other_entry.draft,
                                subject_type: 'ContentElement',
                                subject_id: 9999)

        authorize_for_editor_controller(entry)
        post(:batch,
             params: {
               entry_type: 'scrolled',
               entry_id: entry.id,
               section_id: section.id,
               content_elements: [
                 {typeName: 'textBlock',
                  configuration: {children: 'new'},
                  migrate_comment_threads: [foreign_thread.id]}
               ]
             }, format: 'json', as: :json)

        expect(foreign_thread.reload.subject_id).to eq(9999)
      end

      it 'updates section_perma_id of threads whose content element moves into the section' do
        entry = create(:entry, type_name: 'scrolled')
        source_section = create(:section, revision: entry.draft)
        target_section = create(:section, revision: entry.draft)
        element = create(:content_element, :text_block, section: source_section)
        thread = create(:comment_thread,
                        revision: entry.draft,
                        subject_type: 'ContentElement',
                        subject_id: element.perma_id,
                        section_perma_id: source_section.perma_id)

        authorize_for_editor_controller(entry)
        post(:batch,
             params: {
               entry_type: 'scrolled',
               entry_id: entry.id,
               section_id: target_section.id,
               content_elements: [{id: element.id}]
             }, format: 'json', as: :json)

        expect(thread.reload.section_perma_id).to eq(target_section.perma_id)
      end

      it 'updates section_perma_id of threads on moved in elements when trashing in same batch' do
        entry = create(:entry, type_name: 'scrolled')
        source_section = create(:section, revision: entry.draft)
        target_section = create(:section, revision: entry.draft)
        trashed = create(:content_element, section: target_section)
        element = create(:content_element, :text_block, section: source_section)
        thread = create(:comment_thread,
                        revision: entry.draft,
                        subject_type: 'ContentElement',
                        subject_id: element.perma_id,
                        section_perma_id: source_section.perma_id)

        authorize_for_editor_controller(entry)
        post(:batch,
             params: {
               entry_type: 'scrolled',
               entry_id: entry.id,
               section_id: target_section.id,
               content_elements: [
                 {id: element.id},
                 {id: trashed.id, _delete: true, _trash: true}
               ]
             }, format: 'json', as: :json)

        expect(thread.reload.section_perma_id).to eq(target_section.perma_id)
      end

      it 'leaves section_perma_id untouched for threads that stay in their section' do
        entry = create(:entry, type_name: 'scrolled')
        section = create(:section, revision: entry.draft)
        element = create(:content_element, :text_block, section:)
        thread = create(:comment_thread,
                        revision: entry.draft,
                        subject_type: 'ContentElement',
                        subject_id: element.perma_id,
                        section_perma_id: section.perma_id)

        authorize_for_editor_controller(entry)

        expect {
          post(:batch,
               params: {
                 entry_type: 'scrolled',
                 entry_id: entry.id,
                 section_id: section.id,
                 content_elements: [{id: element.id, configuration: {children: 'x'}}]
               }, format: 'json', as: :json)
        }.not_to(change { thread.reload.updated_at })
      end
    end

    describe '#create' do
      it 'requires authentication' do
        entry = create(:entry, type_name: 'scrolled')
        section = create(:section, revision: entry.draft)

        post(:create,
             params: {
               entry_type: 'scrolled',
               entry_id: entry,
               section_id: section,
               content_element: attributes_for(:content_element, :text_block)
             }, format: 'json')

        expect(response.status).to eq(401)
      end

      it 'succeeds for authorized user' do
        entry = create(:entry, type_name: 'scrolled')
        section = create(:section, revision: entry.draft)

        authorize_for_editor_controller(entry)
        post(:create,
             params: {
               entry_type: 'scrolled',
               entry_id: entry,
               section_id: section,
               content_element: attributes_for(:content_element, :text_block)
             }, format: 'json')

        expect(response.status).to eq(201)
      end

      it 'allows setting the content elements configuration hash' do
        entry = create(:entry, type_name: 'scrolled')
        section = create(:section, revision: entry.draft)

        authorize_for_editor_controller(entry)
        post(:create,
             params: {
               entry_type: 'scrolled',
               entry_id: entry,
               section_id: section,
               content_element: {
                 configuration: {children: 'some content'}
               }
             }, format: 'json')

        expect(section.content_elements.first.configuration).to eq('children' => 'some content')
      end

      it 'allows setting the content elements type name' do
        entry = create(:entry, type_name: 'scrolled')
        section = create(:section, revision: entry.draft)

        authorize_for_editor_controller(entry)
        post(:create,
             params: {
               entry_type: 'scrolled',
               entry_id: entry,
               section_id: section,
               content_element: {
                 type_name: 'textBlock'
               }
             }, format: 'json')

        expect(section.content_elements.first.type_name).to eq('textBlock')
      end

      it 'can handle camel case attributes' do
        entry = create(:entry, type_name: 'scrolled')
        section = create(:section, revision: entry.draft)

        authorize_for_editor_controller(entry)
        post(:create,
             params: {
               entry_type: 'scrolled',
               entry_id: entry,
               section_id: section,
               content_element: {
                 typeName: 'textBlock'
               }
             }, format: 'json')

        expect(section.content_elements.first.type_name).to eq('textBlock')
      end

      it 'renders attributes as camel case' do
        entry = create(:entry, type_name: 'scrolled')
        section = create(:section, revision: entry.draft)

        authorize_for_editor_controller(entry)
        post(:create,
             params: {
               entry_type: 'scrolled',
               entry_id: entry,
               section_id: section,
               content_element: attributes_for(:content_element, :text_block)
             }, format: 'json')
        expect(response.body).to include_json(permaId: a_kind_of(Integer))
      end
    end

    describe '#update' do
      it 'allows updating the content elements configuration hash' do
        entry = create(:entry, type_name: 'scrolled')
        content_element = create(:content_element, :text_block, revision: entry.draft)

        authorize_for_editor_controller(entry)
        patch(:update,
              params: {
                entry_type: 'scrolled',
                entry_id: entry,
                id: content_element,
                content_element: {
                  configuration: {children: 'some content'}
                }
              }, format: 'json')

        expect(content_element.reload.configuration).to eq('children' => 'some content')
        expect(response.status).to eq(204)
      end

      it 'allows updating trashed content elements' do
        entry = create(:entry, type_name: 'scrolled')
        section = create(:section, revision: entry.draft)
        content_element = create(:content_element, :text_block, section:)
        Trash.new(entry.draft).add_content_elements([content_element],
                                                    origin_section: section,
                                                    origin_position: 0)

        authorize_for_editor_controller(entry)
        patch(:update,
              params: {
                entry_type: 'scrolled',
                entry_id: entry,
                id: content_element,
                content_element: {
                  configuration: {children: 'late edit'}
                }
              }, format: 'json')

        expect(content_element.reload.configuration).to eq('children' => 'late edit')
        expect(response.status).to eq(204)
      end

      it 'does not allow updating a content element from a different entry' do
        entry = create(:entry, type_name: 'scrolled')
        other_entry = create(:entry, type_name: 'scrolled')
        content_element_in_other_entry = create(:content_element, revision: other_entry.draft)

        authorize_for_editor_controller(entry)

        patch(:update,
              params: {
                entry_type: 'scrolled',
                entry_id: entry,
                id: content_element_in_other_entry,
                content_element: {
                  configuration: {children: 'some other content'}
                }
              }, format: 'json')

        expect(response.status).to eq(404)
      end

      it 'updates subject_range of comment threads of the updated content element' do
        entry = create(:entry, type_name: 'scrolled')
        content_element = create(:content_element, :text_block, revision: entry.draft)
        thread = create(:comment_thread,
                        revision: entry.draft,
                        subject_type: 'ContentElement',
                        subject_id: content_element.perma_id,
                        subject_range: {'anchor' => {'path' => [0, 0], 'offset' => 0},
                                        'focus' => {'path' => [0, 0], 'offset' => 5}})

        authorize_for_editor_controller(entry)
        patch(:update,
              params: {
                entry_type: 'scrolled',
                entry_id: entry.id,
                id: content_element.id,
                content_element: {configuration: {children: 'xSome text'}},
                comment_thread_subject_ranges: {
                  thread.id.to_s => {anchor: {path: [0, 0], offset: 1},
                                     focus: {path: [0, 0], offset: 6}}
                }
              }, format: 'json', as: :json)

        expect(thread.reload.subject_range).to eq(
          'anchor' => {'path' => [0, 0], 'offset' => 1},
          'focus' => {'path' => [0, 0], 'offset' => 6}
        )
      end

      it 'ignores subject_range entries for threads of other content elements' do
        entry = create(:entry, type_name: 'scrolled')
        content_element = create(:content_element, :text_block, revision: entry.draft)
        other_element = create(:content_element, :text_block, revision: entry.draft)
        thread = create(:comment_thread,
                        revision: entry.draft,
                        subject_type: 'ContentElement',
                        subject_id: other_element.perma_id,
                        subject_range: {'anchor' => {'path' => [0, 0], 'offset' => 0},
                                        'focus' => {'path' => [0, 0], 'offset' => 5}})

        authorize_for_editor_controller(entry)
        patch(:update,
              params: {
                entry_type: 'scrolled',
                entry_id: entry.id,
                id: content_element.id,
                content_element: {configuration: {children: 'text'}},
                comment_thread_subject_ranges: {
                  thread.id.to_s => {anchor: {path: [9, 9], offset: 9},
                                     focus: {path: [9, 9], offset: 9}}
                }
              }, format: 'json', as: :json)

        expect(thread.reload.subject_range).to eq(
          'anchor' => {'path' => [0, 0], 'offset' => 0},
          'focus' => {'path' => [0, 0], 'offset' => 5}
        )
      end

      it 'ignores subject_range entries for threads of a different entry' do
        entry = create(:entry, type_name: 'scrolled')
        content_element = create(:content_element, :text_block, revision: entry.draft)
        other_entry = create(:entry, type_name: 'scrolled')
        thread = create(:comment_thread,
                        revision: other_entry.draft,
                        subject_type: 'ContentElement',
                        subject_id: content_element.perma_id,
                        subject_range: {'anchor' => {'path' => [0, 0], 'offset' => 0},
                                        'focus' => {'path' => [0, 0], 'offset' => 5}})

        authorize_for_editor_controller(entry)
        patch(:update,
              params: {
                entry_type: 'scrolled',
                entry_id: entry.id,
                id: content_element.id,
                content_element: {configuration: {children: 'text'}},
                comment_thread_subject_ranges: {
                  thread.id.to_s => {anchor: {path: [9, 9], offset: 9},
                                     focus: {path: [9, 9], offset: 9}}
                }
              }, format: 'json', as: :json)

        expect(thread.reload.subject_range).to eq(
          'anchor' => {'path' => [0, 0], 'offset' => 0},
          'focus' => {'path' => [0, 0], 'offset' => 5}
        )
      end

      it 'ignores non-subject_range keys in comment_thread_subject_ranges' do
        entry = create(:entry, type_name: 'scrolled')
        content_element = create(:content_element, :text_block, revision: entry.draft)
        thread = create(:comment_thread,
                        revision: entry.draft,
                        subject_type: 'ContentElement',
                        subject_id: content_element.perma_id,
                        subject_range: {'anchor' => {'path' => [0, 0], 'offset' => 0},
                                        'focus' => {'path' => [0, 0], 'offset' => 5}},
                        resolved_at: nil)

        authorize_for_editor_controller(entry)
        patch(:update,
              params: {
                entry_type: 'scrolled',
                entry_id: entry.id,
                id: content_element.id,
                content_element: {configuration: {}},
                comment_thread_subject_ranges: {
                  thread.id.to_s => {
                    anchor: {path: [0, 0], offset: 1},
                    focus: {path: [0, 0], offset: 6},
                    resolved_at: '2030-01-01',
                    subject_id: 9999
                  }
                }
              }, format: 'json', as: :json)

        thread.reload
        expect(thread.resolved_at).to be_nil
        expect(thread.subject_id).to eq(content_element.perma_id)
      end
    end

    describe '#order' do
      it 'updates position of content elements according to given params order' do
        entry = create(:entry, type_name: 'scrolled')
        section = create(:section, revision: entry.draft)
        content_elements = create_list(:content_element, 2, :text_block, section:)

        authorize_for_editor_controller(entry)

        put(:order,
            params: {
              entry_type: 'scrolled',
              entry_id: entry.id,
              section_id: section,
              ids: [content_elements.first.id, content_elements.last.id]
            }, format: 'json')

        expect(content_elements.first.reload.position).to eq(0)
        expect(content_elements.last.reload.position).to eq(1)
      end

      it 'does not allow moving a content element to a section of a different entry' do
        entry = create(:entry, type_name: 'scrolled')
        content_element = create(:content_element, revision: entry.draft)
        other_entry = create(:entry, type_name: 'scrolled')
        section_in_other_entry = create(:section, revision: other_entry.draft)

        authorize_for_editor_controller(entry)
        put(:order,
            params: {
              entry_type: 'scrolled',
              entry_id: entry.id,
              section_id: section_in_other_entry,
              ids: [content_element.id]
            }, format: 'json')

        expect(response.status).to eq(404)
      end
    end

    describe '#destroy' do
      it 'deletes the content element' do
        entry = create(:entry, type_name: 'scrolled')
        section = create(:section, revision: entry.draft)
        content_element = create(:content_element, :text_block, section:)

        authorize_for_editor_controller(entry)
        delete(:destroy,
               params: {
                 entry_type: 'scrolled',
                 entry_id: entry.id,
                 id: content_element
               }, format: 'json')

        expect(section).to have(0).content_elements
        expect(response.status).to eq(204)
      end

      it 'does not allow deleting a content element from a different entry' do
        entry = create(:entry, type_name: 'scrolled')
        other_entry = create(:entry, type_name: 'scrolled')
        content_element_in_other_entry = create(:content_element, revision: other_entry.draft)

        authorize_for_editor_controller(entry)
        delete(:destroy,
               params: {
                 entry_type: 'scrolled',
                 entry_id: entry.id,
                 id: content_element_in_other_entry
               }, format: 'json')

        expect(response.status).to eq(404)
      end
    end
  end
end
