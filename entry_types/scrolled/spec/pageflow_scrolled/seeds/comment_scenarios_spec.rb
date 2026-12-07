require 'spec_helper'

module PageflowScrolled
  module Seeds
    RSpec.describe CommentScenarios do
      let(:entry) { create(:entry, type_name: 'scrolled') }
      let(:viewer) { create(:user) }
      let(:other) { create(:user) }

      before do
        create(:content_element, revision: entry.draft, type_name: 'inlineImage')
        create(:content_element, revision: entry.draft, type_name: 'inlineImage')
      end

      def scenarios
        CommentScenarios.new(entry:, viewer:, other:)
      end

      def unread_kinds
        reads = Pageflow::CommentThreadRead.read_at_by_perma_id(entry:, user: viewer)

        entry.draft.comment_threads.reload.order(:id).map do |thread|
          Pageflow::CommentThreadActivity
            .unread_events(thread, read_at: reads[thread.perma_id], user: viewer)
            .map(&:kind)
        end
      end

      it 'sets up unread new thread' do
        scenarios.run(:new_thread)

        expect(unread_kinds).to eq([[:topic]])
      end

      it 'sets up unread thread from the day before' do
        scenarios.run(:day_old_thread)

        expect(unread_kinds).to eq([[:topic]])
        expect(entry.draft.comment_threads.first.created_at).to be_within(1.minute).of(1.day.ago)
      end

      it 'sets up thread without unread activity' do
        scenarios.run(:read_thread)

        expect(unread_kinds).to eq([[]])
      end

      it 'sets up unread reply' do
        scenarios.run(:unread_reply)

        expect(unread_kinds).to eq([[:reply]])
      end

      it 'sets up unread reply in thread started by viewer' do
        scenarios.run(:unread_reply_to_viewer)

        expect(unread_kinds).to eq([[:reply]])
        expect(entry.draft.comment_threads.first.creator).to eq(viewer)
      end

      it 'sets up unread resolution' do
        scenarios.run(:unread_resolution)

        expect(unread_kinds).to eq([[:resolution]])
      end

      it 'sets up resolved thread with unread reply' do
        scenarios.run(:resolved_with_unread_reply)

        expect(unread_kinds).to eq([[:reply]])
        expect(entry.draft.comment_threads.first).to be_resolved
      end

      it 'does not count own replies as unread' do
        scenarios.run(:own_reply)

        expect(unread_kinds).to eq([[]])
      end

      it 'combines scenarios' do
        scenarios.run(:mixed_feed)

        expect(unread_kinds).to eq([[:topic], [], [:reply], [:reply], [:reply], [:topic]])
      end

      it 'makes combined scenarios notify the viewer' do
        scenarios.run(:mixed_feed)

        summary = Pageflow::EntryCommentSummary.for_entries([entry], user: viewer)[entry.id]

        expect(summary).to be_notifying
      end

      it 'adds to existing threads' do
        scenarios.run(:new_thread)
        scenarios.run(:read_thread)

        expect(unread_kinds).to eq([[:topic], []])
      end

      it 'spreads threads across inline images' do
        scenarios.run(:new_thread)
        scenarios.run(:new_thread)

        expect(entry.draft.comment_threads.map(&:subject_id).uniq.size).to eq(2)
      end

      it 'sets section perma id of threads' do
        scenarios.run(:new_thread)

        thread = entry.draft.comment_threads.first
        content_element = ContentElement.find_by_perma_id(thread.subject_id)

        expect(thread.section_perma_id).to eq(content_element.section.perma_id)
      end

      it 'backdates activity' do
        CommentScenarios.new(entry:, viewer:, other:, at: 2.days.ago).run(:new_thread)

        expect(entry.draft.comment_threads.first.created_at).to be_within(1.minute).of(2.days.ago)
      end

      it 'fails for unknown scenario' do
        expect { scenarios.run(:unknown) }.to raise_error(ArgumentError, /unknown/)
      end

      describe '#clear' do
        it 'removes threads and read state of entry' do
          scenarios.run(:read_thread)

          scenarios.clear

          expect(entry.draft.comment_threads).to be_empty
          expect(Pageflow::CommentThreadRead.where(entry:)).to be_empty
        end
      end

      it 'lets backdated activity count as unread' do
        viewer.update!(unread_comments_since_at: Time.current)

        CommentScenarios.new(entry:, viewer:, other:, at: 2.days.ago).run(:new_thread)

        expect(unread_kinds).to eq([[:topic]])
      end

      it 'keeps earlier unread comments since time of viewer' do
        since = 1.week.ago.change(usec: 0)
        viewer.update!(unread_comments_since_at: since)

        scenarios.run(:new_thread)

        expect(viewer.reload.unread_comments_since_at).to eq(since)
      end
    end
  end
end
