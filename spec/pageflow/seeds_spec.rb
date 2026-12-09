require 'spec_helper'

module Pageflow
  module SeedsDsl
    extend Seeds
  end

  describe Seeds do
    describe '#account' do
      it 'creates account' do
        account = SeedsDsl.account(name: 'example')

        expect(account).to be_persisted
      end

      it 'does not create account if account with that name exists' do
        account = create(:account, name: 'example')

        result = SeedsDsl.account(name: 'example')

        expect(result).to eq(account)
      end

      it 'creates default site' do
        account = SeedsDsl.account(name: 'example')

        expect(account.default_site).to be_persisted
      end

      it 'allows overriding default site' do
        account = SeedsDsl.account(name: 'example') do |created_account|
          created_account.name = 'example'

          SeedsDsl.build_default_site_for(created_account) do |site|
            site.imprint_link_label = 'Other Text'
          end
        end

        expect(account.default_site.imprint_link_label).to eq('Other Text')
      end
    end

    describe '#user' do
      it 'creates user' do
        user = SeedsDsl.user(email: 'editor@example.com')

        expect(user).to be_persisted
      end

      it 'does not create user if user with email exists' do
        user = create(:user, email: 'editor@example.com')

        result = SeedsDsl.user(email: 'editor@example.com')

        expect(result).to eq(user)
      end

      it 'sets password confirmation' do
        user = SeedsDsl.user(email: 'editor@example.com', password: '!Other123')

        expect(user).to be_persisted
      end

      it 'uses default user password' do
        SeedsDsl.default_user_password('!Other123')
        user = SeedsDsl.user(email: 'editor@example.com')

        expect(user.valid_password?('!Other123')).to be true
      end

      it 'allows overriding attributes in block' do
        user = SeedsDsl.user(email: 'editor@exmaple.com') do |created_user|
          created_user.first_name = 'Waldemar'
        end

        expect(user).to be_persisted
      end
    end

    describe '#sample_entry' do
      it 'creates entry for account' do
        entry = SeedsDsl.sample_entry(account: create(:account), title: 'Example')

        expect(entry).to be_persisted
      end

      it 'does not create entry if entry with same title exists for account' do
        account = create(:account)
        entry = create(:entry, account:, title: 'Example')

        result = SeedsDsl.sample_entry(account:, title: 'Example')

        expect(result).to eq(entry)
      end

      it 'creates sample storyline' do
        entry = SeedsDsl.sample_entry(account: create(:account), title: 'Example')

        expect(entry.draft.storylines).not_to be_empty
      end

      it 'creates sample chapters' do
        entry = SeedsDsl.sample_entry(account: create(:account), title: 'Example')

        expect(entry.draft.chapters).not_to be_empty
      end

      it 'creates pages without text' do
        entry = SeedsDsl.sample_entry(account: create(:account), title: 'Example')

        expect(entry.draft.chapters.first.pages.first['configuration']['text'])
          .to be_empty
      end

      it 'allows creating pages with text' do
        entry = SeedsDsl.sample_entry(account: create(:account), title: 'Example',
                                      text: 'All is discovered')

        expect(entry.draft.chapters.first.pages.first['configuration']['text'])
          .to match('All is discovered')
      end

      it 'allows overriding attributes in block' do
        account = create(:account)
        site = create(:site, account:)

        entry = SeedsDsl.sample_entry(account:, title: 'Example') do |created_entry|
          created_entry.site = site
        end

        expect(entry.site).to eq(site)
      end
    end

    describe '#membership' do
      it 'creates entry membership' do
        user = create(:user)
        entry = create(:entry)

        SeedsDsl.membership(user:, entity: entry, role: :previewer)

        expect(entry.users).to include(user)
        expect(user.entries).to include(entry)
      end

      it 'creates account membership' do
        user = create(:user)
        account = create(:account)

        SeedsDsl.membership(user:, entity: account, role: :member)

        expect(account.users).to include(user)
        expect(user.accounts).to include(account)
      end
    end

    describe '#comment_thread' do
      it 'creates thread with first comment on draft' do
        entry = create(:entry)
        user = create(:user)

        thread = SeedsDsl.comment_thread(entry:,
                                         creator: user,
                                         subject_type: 'ContentElement',
                                         subject_id: 10,
                                         body: 'A topic')

        expect(thread.revision).to eq(entry.draft)
        expect(thread.comments.map(&:body)).to eq(['A topic'])
        expect(thread.comments.first.creator).to eq(user)
      end

      it 'backdates thread and first comment' do
        at = 2.days.ago.change(usec: 0)

        thread = SeedsDsl.comment_thread(entry: create(:entry),
                                         creator: create(:user),
                                         subject_type: 'ContentElement',
                                         subject_id: 10,
                                         body: 'A topic',
                                         at:)

        expect(thread.created_at).to eq(at)
        expect(thread.comments.first.created_at).to eq(at)
      end

      it 'supports subject range and quote' do
        range = {'anchor' => {'path' => [0, 0], 'offset' => 0},
                 'focus' => {'path' => [0, 0], 'offset' => 4}}

        thread = SeedsDsl.comment_thread(entry: create(:entry),
                                         creator: create(:user),
                                         subject_type: 'ContentElement',
                                         subject_id: 10,
                                         subject_range: range,
                                         body: 'Typo',
                                         quote: 'Some')

        expect(thread.reload.subject_range).to eq(range)
        expect(thread.comments.first.quote).to eq('Some')
      end
    end

    describe '#comment_reply' do
      it 'adds backdated comment to thread' do
        thread = create(:comment_thread)
        user = create(:user)
        at = 1.day.ago.change(usec: 0)

        comment = SeedsDsl.comment_reply(thread, creator: user, body: 'A reply', at:)

        expect(comment.reload).to have_attributes(comment_thread: thread,
                                                  creator: user,
                                                  body: 'A reply',
                                                  created_at: at)
      end
    end

    describe '#resolve_comment_thread' do
      it 'resolves thread at given time' do
        thread = create(:comment_thread)
        user = create(:user)
        at = 1.day.ago.change(usec: 0)

        SeedsDsl.resolve_comment_thread(thread, user:, at:)

        expect(thread.reload).to have_attributes(resolver: user, resolved_at: at)
      end
    end

    describe '#mark_comment_thread_read' do
      it 'records read time for user' do
        entry = create(:entry)
        thread = create(:comment_thread, revision: entry.draft)
        user = create(:user)
        at = 1.day.ago.change(usec: 0)

        SeedsDsl.mark_comment_thread_read(thread, user:, at:)

        expect(CommentThreadRead.read_at_by_perma_id(entry:, user:))
          .to eq(thread.perma_id => at)
      end
    end

    describe '#include_comment_activity_in_unread' do
      it 'moves unread comments since time of user back' do
        user = create(:user, unread_comments_since_at: Time.current)
        after = 2.days.ago.change(usec: 0)

        SeedsDsl.include_comment_activity_in_unread(user, after:)

        expect(user.reload.unread_comments_since_at).to eq(after)
      end

      it 'keeps earlier unread comments since time' do
        since = 1.week.ago.change(usec: 0)
        user = create(:user, unread_comments_since_at: since)

        SeedsDsl.include_comment_activity_in_unread(user, after: 2.days.ago)

        expect(user.reload.unread_comments_since_at).to eq(since)
      end
    end

    describe '#clear_comment_threads' do
      it 'removes threads and read state of entry' do
        entry = create(:entry)
        thread = create(:comment_thread, revision: entry.draft)
        SeedsDsl.mark_comment_thread_read(thread, user: create(:user))

        SeedsDsl.clear_comment_threads(entry)

        expect(entry.draft.comment_threads).to be_empty
        expect(CommentThreadRead.where(entry:)).to be_empty
      end

      it 'keeps threads of other entries' do
        entry = create(:entry)
        other_thread = create(:comment_thread)

        SeedsDsl.clear_comment_threads(entry)

        expect(CommentThread.exists?(other_thread.id)).to eq(true)
      end
    end
  end
end
