module PageflowScrolled
  # @api private
  class FragmentLibrary
    attr_reader :entry, :account

    delegate :id, to: :entry, allow_nil: true

    def self.all
      Query.new(Pageflow::Entry.where(fragment_library: 'shared'))
    end

    def self.where(...)
      all.where(...)
    end

    def self.shared_for_account(account)
      entry = Pageflow::Entry
              .where(account:, type_name: 'scrolled', fragment_library: 'shared')
              .order(:id)
              .first

      new(entry && Pageflow::DraftEntry.new(entry), account:)
    end

    def self.for_extraction(account:, library_id: nil, new_library_title: nil)
      if library_id.present?
        where(account:).find(library_id)
      elsif new_library_title.present?
        new(nil, account:, title: new_library_title.strip)
      else
        shared_for_account(account)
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

    def persist!(locale:)
      return if persisted?

      @entry = create_entry(locale:)
    end

    def copy_sections_to(fragment_perma_id:, entry:, chapter:)
      SectionsCopy
        .new(source_entry: self.entry, destination_entry: entry)
        .perform(fragment_chapter(fragment_perma_id).sections, chapter:)
    end

    def prepare_content_elements_for(fragment_perma_id:, entry:)
      rewrite = FileReferencesRewrite.new(source_entry: self.entry, destination_entry: entry)

      content_elements_fragment_chapter(fragment_perma_id).content_elements.map do |content_element|
        ContentElement.new(
          type_name: content_element.type_name,
          configuration: rewrite.content_element_configuration(content_element.type_name,
                                                               content_element.configuration)
        )
      end
    end

    private

    def fragment_chapter(perma_id)
      content.chapters.find { |chapter| chapter.perma_id == perma_id.to_i } ||
        raise(ActiveRecord::RecordNotFound)
    end

    def content_elements_fragment_chapter(perma_id)
      chapter = fragment_chapter(perma_id)

      raise ActiveRecord::RecordNotFound unless chapter.configuration.dig('fragment', 'kind') ==
                                                'contentElements'

      chapter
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
