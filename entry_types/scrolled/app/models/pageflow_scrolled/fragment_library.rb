module PageflowScrolled
  # @api private
  class FragmentLibrary
    attr_reader :entry

    delegate :id, :account, to: :entry

    def self.all
      Query.new(Pageflow::Entry.fragment_libraries)
    end

    def self.where(...)
      all.where(...)
    end

    def self.suggestion_for(account)
      return if Pageflow::Entry.fragment_libraries.exists?(account:, type_name: 'scrolled')

      new(nil, account:)
    end

    def self.available_for(entry)
      where(account: entry.account, id: entry.to_model.fragment_library_entry_ids)
    end

    def self.for_extraction(entry:, library_id: nil, new_library_title: nil)
      if library_id.present?
        available_for(entry).find(library_id)
      elsif new_library_title.present?
        new(nil, account: entry.account, title: new_library_title.strip)
      else
        suggestion_for(entry.account) || raise(ActiveRecord::RecordNotFound)
      end
    end

    def self.default_title(locale:)
      I18n.t('pageflow_scrolled.fragment_library.title', locale: locale == 'de' ? :de : :en)
    end

    def initialize(entry, account: entry.account, title: nil)
      @entry = entry || new_entry(account)
      @new_title = title
    end

    def persisted?
      entry.persisted?
    end

    def draft_entry
      @draft_entry ||= Pageflow::DraftEntry.new(entry) if persisted?
    end

    def title(locale: nil)
      persisted? ? entry.title : @new_title || self.class.default_title(locale:)
    end

    def revision
      entry.draft
    end

    def content
      @content ||= RevisionContent.new(revision, include_hidden: true)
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

      entry.update!(title: title(locale:))
      assign_to(source_entry) if source_entry
    end

    private

    def new_entry(account)
      Pageflow::Entry.new(account:,
                          site: account.default_site,
                          type_name: 'scrolled',
                          fragment_library: 'shared')
    end

    def assign_to(source_entry)
      return if source_entry.to_model.fragment_library?

      source_entry.to_model.fragment_library_entries << entry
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
        FragmentLibrary.new(entry)
      end
    end
  end
end
