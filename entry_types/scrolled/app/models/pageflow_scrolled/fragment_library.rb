module PageflowScrolled
  # @api private
  class FragmentLibrary
    attr_reader :entry, :account

    delegate :id, to: :entry, allow_nil: true

    def self.all
      Query.new(Pageflow::Entry.fragment_libraries)
    end

    def self.where(...)
      all.where(...)
    end

    def self.shared_for_account(account)
      entry = Pageflow::Entry.fragment_libraries.where(account:, type_name: 'scrolled').first

      new(entry && Pageflow::DraftEntry.new(entry), account:)
    end

    def self.available_for(entry)
      where(account: entry.account,
            id: [shared_for_account(entry.account).id,
                 *entry.to_model.fragment_library_entry_ids])
    end

    def self.for_extraction(entry:, library_id: nil, new_library_title: nil)
      if library_id.present?
        available_for(entry).find(library_id)
      elsif new_library_title.present?
        new(nil, account: entry.account, title: new_library_title.strip)
      else
        shared_for_account(entry.account)
      end
    end

    def self.default_title(locale:)
      I18n.t('pageflow_scrolled.fragment_library.title', locale: locale == 'de' ? :de : :en)
    end

    def initialize(entry, account: entry.account, title: nil)
      @entry = entry
      @account = account
      @new_title = title
    end

    def persisted?
      entry.present?
    end

    def title(locale: nil)
      entry ? entry.entry_title : @new_title || self.class.default_title(locale:)
    end

    def content
      @content ||= RevisionContent.new(entry.draft, include_hidden: true)
    end

    def fragments
      Fragment::Collection.new(self)
    end

    def sections_fragments
      Fragment::Collection.new(self, SectionsFragment)
    end

    def content_elements_fragments
      Fragment::Collection.new(self, ContentElementsFragment)
    end

    def persist!(locale:, source_entry: nil)
      return if persisted?

      @entry = create_entry(locale:)
      assign_to(source_entry) if source_entry && @new_title
    end

    private

    def assign_to(source_entry)
      return if source_entry.to_model.fragment_library?

      source_entry.to_model.fragment_library_entries << @entry.to_model
    end

    def create_entry(locale:)
      Pageflow::DraftEntry.new(
        Pageflow::Entry.create!(
          account:,
          site: account.default_site,
          type_name: 'scrolled',
          fragment_library: 'shared',
          title: title(locale:)
        )
      )
    end

    # @api private
    class Query
      include Enumerable

      def initialize(entries)
        @entries = entries
      end

      def model
        FragmentLibrary
      end

      def all
        self
      end

      def none
        Query.new(@entries.none)
      end

      def where(...)
        Query.new(@entries.where(...))
      end

      def merge(entries)
        Query.new(@entries.merge(entries))
      end

      def find(id)
        library(@entries.find(id))
      end

      def each(&)
        @entries.order(:id).map { |entry| library(entry) }.each(&)
      end

      private

      def library(entry)
        FragmentLibrary.new(Pageflow::DraftEntry.new(entry))
      end
    end
  end
end
