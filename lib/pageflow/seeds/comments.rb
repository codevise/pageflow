module Pageflow
  module Seeds
    # Seed helpers to create comment threads, replies and read state
    # for review features. Included in {Seeds}.
    #
    # Pass `at` to backdate activity. Activity of other users only
    # counts as unread for a user if it happened after the user's
    # `unread_comments_since_at`.
    #
    # @example
    #
    #   thread = comment_thread(entry:,
    #                           creator: reviewer,
    #                           subject_type: 'ContentElement',
    #                           subject_id: content_element.perma_id,
    #                           body: 'Typo in the first line',
    #                           at: 2.hours.ago)
    #   mark_comment_thread_read(thread, user: editor, at: 1.hour.ago)
    #   comment_reply(thread, creator: reviewer, body: 'Still there')
    module Comments
      # Create a {CommentThread} with its first comment on the draft of
      # an entry.
      #
      # @param [Entry] entry
      # @param [User] creator
      # @param [String] subject_type  e.g. `'ContentElement'` or `'Section'`
      # @param [Integer] subject_id  perma id of the subject
      # @param [String] body  body of the first comment
      # @param [Integer] section_perma_id  optional
      # @param [Hash] subject_range  optional range of text the thread
      #   refers to
      # @param [String] quote  optional text the first comment refers to
      # @param [Time] at  creation time
      # @return [CommentThread]
      def comment_thread(entry:, creator:, subject_type:, subject_id:, body:,
                         section_perma_id: nil, subject_range: nil, quote: nil,
                         at: Time.current)
        thread = entry.draft.comment_threads.create!(subject_type:,
                                                     subject_id:,
                                                     section_perma_id:,
                                                     subject_range:,
                                                     creator:,
                                                     created_at: at,
                                                     updated_at: at)
        comment_reply(thread, creator:, body:, quote:, at:)
        thread
      end

      # Add a comment to a {CommentThread}.
      #
      # @param [CommentThread] thread
      # @param [User] creator
      # @param [String] body
      # @param [String] quote  optional text the comment refers to
      # @param [Time] at  creation time
      # @return [Comment]
      def comment_reply(thread, creator:, body:, quote: nil, at: Time.current)
        thread.comments.create!(creator:, body:, quote:, created_at: at, updated_at: at)
      end

      # Mark a {CommentThread} resolved.
      #
      # @param [CommentThread] thread
      # @param [User] user  resolver
      # @param [Time] at  resolution time
      # @return [CommentThread]
      def resolve_comment_thread(thread, user:, at: Time.current)
        thread.update!(resolved_at: at, resolver: user)
        thread
      end

      # Record that a user has read a {CommentThread} up to a point in
      # time.
      #
      # @param [CommentThread] thread
      # @param [User] user
      # @param [Time] at
      def mark_comment_thread_read(thread, user:, at: Time.current)
        CommentThreadRead.mark(entry: thread.revision.entry,
                               user:,
                               comment_thread_perma_ids: [thread.perma_id],
                               read_at: at)
      end

      # Let activity of other users after the given time count as
      # unread for a user, even if it happened before the user's
      # `unread_comments_since_at`. Leaves earlier values unchanged.
      #
      # @param [User] user
      # @param [Time] after
      def include_comment_activity_in_unread(user, after:)
        return unless user.unread_comments_since_at&.after?(after)

        user.update!(unread_comments_since_at: after)
      end

      # Remove all comment threads of the draft of an entry and the
      # read state of all users for the entry.
      #
      # @param [Entry] entry
      def clear_comment_threads(entry)
        entry.draft.comment_threads.destroy_all
        CommentThreadRead.where(entry:).delete_all
      end
    end
  end
end
