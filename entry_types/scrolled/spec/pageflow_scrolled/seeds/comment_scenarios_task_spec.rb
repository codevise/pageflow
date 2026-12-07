require 'spec_helper'

require 'support/helpers/suppress_output_test_helper'

module PageflowScrolled
  module Seeds
    RSpec.describe CommentScenariosTask do
      around do |example|
        suppress_output { example.run }
      end

      let(:shell) { Thor::Shell::Basic.new }

      def run_task(scenario = nil, env: {})
        CommentScenariosTask.new(env:, shell:).run(scenario)
      end

      def qa_entry
        Pageflow::Entry.find_by!(title: 'Comments QA')
      end

      it 'sets up scenario on comments QA entry' do
        run_task('new_thread')

        expect(qa_entry.draft.comment_threads.count).to eq(1)
      end

      it 'lets threads attach to inline images of comments QA entry' do
        run_task('new_thread', env: {'KEEP' => '1'})
        run_task('new_thread', env: {'KEEP' => '1'})

        subject_ids = qa_entry.draft.comment_threads.map(&:subject_id)
        type_names = ContentElement.where(perma_id: subject_ids).map(&:type_name)

        expect(type_names).to eq(%w[inlineImage inlineImage])
      end

      it 'enables commenting on comments QA entry' do
        run_task('new_thread')

        expect(qa_entry.enabled_feature_names).to include('commenting')
      end

      it 'reuses comments QA entry' do
        run_task('new_thread')
        run_task('new_thread')

        expect(Pageflow::Entry.where(title: 'Comments QA').count).to eq(1)
      end

      it 'lets activity come from reviewer with access to entry' do
        run_task('new_thread')

        creator = qa_entry.draft.comment_threads.first.creator

        expect(creator.email).to eq('reviewer@example.com')
        expect(qa_entry.users).to include(creator)
      end

      it 'sets up activity for admin by default' do
        run_task('read_thread')

        user = Pageflow::CommentThreadRead.first.user

        expect(user.email).to eq('admin@example.com')
      end

      it 'supports passing viewer and other' do
        run_task('read_thread', env: {'VIEWER' => 'viewer@example.com',
                                      'OTHER' => 'other@example.com'})

        expect(Pageflow::CommentThreadRead.first.user.email).to eq('viewer@example.com')
        expect(qa_entry.draft.comment_threads.first.creator.email).to eq('other@example.com')
      end

      it 'clears existing threads by default' do
        run_task('new_thread')
        run_task('new_thread')

        expect(qa_entry.draft.comment_threads.count).to eq(1)
      end

      it 'keeps existing threads if KEEP is set' do
        run_task('new_thread')
        run_task('new_thread', env: {'KEEP' => '1'})

        expect(qa_entry.draft.comment_threads.count).to eq(2)
      end

      it 'supports passing entry by title' do
        entry = create(:entry, type_name: 'scrolled', title: 'Other entry')
        create(:content_element, revision: entry.draft, type_name: 'inlineImage')

        run_task('new_thread', env: {'ENTRY' => 'Other entry'})

        expect(entry.draft.comment_threads.count).to eq(1)
      end

      it 'supports passing entry by id' do
        entry = create(:entry, type_name: 'scrolled')
        create(:content_element, revision: entry.draft, type_name: 'inlineImage')

        run_task('new_thread', env: {'ENTRY' => entry.id.to_s})

        expect(entry.draft.comment_threads.count).to eq(1)
      end

      it 'supports backdating activity' do
        run_task('new_thread', env: {'AT' => '2.days.ago'})

        expect(qa_entry.draft.comment_threads.first.created_at)
          .to be_within(1.minute).of(2.days.ago)
      end

      it 'supports passing absolute time' do
        run_task('new_thread', env: {'AT' => '2026-11-03 10:00'})

        expect(qa_entry.draft.comment_threads.first.created_at)
          .to eq(Time.zone.parse('2026-11-03 10:00'))
      end

      describe 'without scenario' do
        it 'prompts for scenario by number' do
          allow(shell).to receive(:ask).and_return('1')

          run_task

          expect(shell).to have_received(:ask).with('Scenario:')
          expect(qa_entry.draft.comment_threads.count).to eq(1)
        end

        it 'prompts for scenario by name' do
          allow(shell).to receive(:ask).and_return('read_thread')

          run_task

          expect(Pageflow::CommentThreadRead.count).to eq(1)
        end

        it 'prompts again for unknown answer' do
          allow(shell).to receive(:ask).and_return('unknown', 'new_thread')

          run_task

          expect(shell).to have_received(:ask).twice
        end
      end
    end
  end
end
