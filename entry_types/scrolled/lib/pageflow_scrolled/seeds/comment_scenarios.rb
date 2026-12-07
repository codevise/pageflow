module PageflowScrolled
  module Seeds
    # Named states of comment threads to set up on a scrolled entry
    # for manual testing of review features. Run them via `rake
    # pageflow_scrolled:seeds:comments`.
    #
    # A scenario describes activity of an `other` user as seen by a
    # `viewer`, relative to a point in time `at`. Each scenario
    # creates its own threads and only marks those read, so scenarios
    # can be combined and run on top of existing threads.
    #
    # @example Adding a scenario
    #
    #   scenario :unread_reply, 'Read thread with a new reply' do
    #     thread = comment_thread_by(other, 'A topic', at: at - 2.hours)
    #     mark_read(thread, at: at - 1.hour)
    #     comment_reply(thread, creator: other, body: 'A reply', at:)
    #   end
    class CommentScenarios
      include Pageflow::Seeds::Comments

      Scenario = Struct.new(:name, :description, :block)

      class << self
        def all
          @all ||= []
        end

        def find(name)
          all.find { |scenario| scenario.name.to_s == name.to_s } ||
            raise(ArgumentError, "Unknown comment scenario '#{name}'")
        end

        private

        def scenario(name, description, &block)
          all << Scenario.new(name, description, block)
        end
      end

      scenario :new_thread, 'Someone else starts a thread' do
        comment_thread_by(other, 'New thread: Should this mention the release date?', at:)
      end

      scenario :day_old_thread, 'Unread thread started the day before' do
        comment_thread_by(other, 'Day old thread: Is this still up to date?', at: at - 1.day)
      end

      scenario :read_thread, 'Thread the viewer has read completely' do
        thread = comment_thread_by(other, 'Read thread: Nice wording here.', at: at - 2.hours)
        mark_read(thread, at: at - 1.hour)
      end

      scenario :unread_reply, 'Read thread with a new reply from someone else' do
        thread = comment_thread_by(other, 'Unread reply: Can we shorten this?', at: at - 2.hours)
        mark_read(thread, at: at - 1.hour)
        comment_reply(thread, creator: other, body: 'Unread reply: Any news on this?', at:)
      end

      scenario :unread_reply_to_viewer, 'Thread started by the viewer with a new reply' do
        thread = comment_thread_by(viewer, 'Reply to viewer: Should we swap these?',
                                   at: at - 2.hours)
        mark_read(thread, at: at - 1.hour)
        comment_reply(thread, creator: other, body: 'Reply to viewer: Yes, go ahead.', at:)
      end

      scenario :unread_resolution, 'Read thread resolved by someone else' do
        thread = comment_thread_by(other, 'Unread resolution: Image is blurry.', at: at - 2.hours)
        mark_read(thread, at: at - 1.hour)
        resolve_comment_thread(thread, user: other, at:)
      end

      scenario :resolved_with_unread_reply, 'Resolved thread with a new reply' do
        thread = comment_thread_by(other, 'Resolved with unread reply: Typo here.',
                                   at: at - 3.hours)
        resolve_comment_thread(thread, user: other, at: at - 2.hours)
        mark_read(thread, at: at - 1.hour)
        comment_reply(thread, creator: other, body: 'Found another one.', at:)
      end

      scenario :own_reply, 'Thread where only the viewer replied since reading' do
        thread = comment_thread_by(other, 'Own reply: Please check the link.', at: at - 2.hours)
        mark_read(thread, at: at - 1.hour)
        comment_reply(thread, creator: viewer, body: 'Done.', at:)
      end

      scenario :mixed_feed, 'Read, unread and resolved threads side by side' do
        run(:day_old_thread, :read_thread, :unread_reply, :unread_reply_to_viewer,
            :resolved_with_unread_reply, :new_thread)
      end

      attr_reader :entry, :viewer, :other, :at

      def initialize(entry:, viewer:, other:, at: Time.current)
        @entry = entry
        @viewer = viewer
        @other = other
        @at = at
      end

      def run(*names)
        include_backdated_activity_in_unread
        names.each { |name| instance_exec(&self.class.find(name).block) }
      end

      def clear
        entry.draft.comment_threads.destroy_all
        Pageflow::CommentThreadRead.where(entry:).delete_all
      end

      private

      def include_backdated_activity_in_unread
        earliest = at - 1.week

        return unless viewer.unread_comments_since_at&.after?(earliest)

        viewer.update!(unread_comments_since_at: earliest)
      end

      def comment_thread_by(creator, body, at:)
        content_element = next_subject

        comment_thread(entry:,
                       creator:,
                       subject_type: 'ContentElement',
                       subject_id: content_element.perma_id,
                       section_perma_id: content_element.section.perma_id,
                       body:,
                       at:)
      end

      def mark_read(thread, at:)
        mark_comment_thread_read(thread, user: viewer, at:)
      end

      def next_subject
        @subjects ||= ContentElement.all_for_revision(entry.draft)
                                    .where(type_name: 'inlineImage')
                                    .reorder(:id)
                                    .to_a
        @subject_index ||= entry.draft.comment_threads.count

        raise ArgumentError, "Entry '#{entry.title}' has no inline images" if @subjects.empty?

        @subjects[@subject_index % @subjects.length].tap { @subject_index += 1 }
      end
    end
  end
end
