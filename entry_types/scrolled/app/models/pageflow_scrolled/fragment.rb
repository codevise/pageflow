module PageflowScrolled
  # @api private
  class Fragment
    def self.for(library, chapter)
      type = [SectionsFragment, ContentElementsFragment].find do |candidate|
        candidate.kind == chapter.configuration.dig('fragment', 'kind')
      end

      type&.new(library, chapter)
    end

    def self.create(library, title:, category:)
      storyline = library.content.main_storyline

      new(library,
          storyline.chapters.create!(
            position: (storyline.chapters.maximum(:position) || -1) + 1,
            configuration: chapter_configuration(title:, category:)
          ))
    end

    def self.chapter_configuration(title:, category:)
      fragment = {'kind' => kind, 'category' => category.presence&.strip}.compact

      {
        'title' => title.presence&.strip,
        'fragment' => fragment.presence
      }.compact
    end

    attr_reader :library, :chapter

    def initialize(library, chapter)
      @library = library
      @chapter = chapter
    end

    def update(title: chapter.configuration['title'],
               category: chapter.configuration.dig('fragment', 'category'))
      chapter.update!(
        configuration: chapter.configuration
                              .except('title', 'fragment')
                              .merge(self.class.chapter_configuration(title:, category:))
      )
    end

    # @api private
    class Collection
      def initialize(library, type = nil)
        @library = library
        @type = type
      end

      def find(perma_id)
        chapter = Chapter.all_for_revision(@library.entry.draft).find_by!(perma_id:)
        fragment = Fragment.for(@library, chapter)

        raise ActiveRecord::RecordNotFound unless fragment && (!@type || fragment.is_a?(@type))

        fragment
      end

      def extract_from(entry:, title:, category:, **items)
        ActiveRecord::Base.transaction do
          @library.persist!(locale: entry.locale, source_entry: entry)

          @type.create(@library, title:, category:).tap do |fragment|
            fragment.copy_from(entry:, **items)
          end
        end
      end
    end
  end
end
