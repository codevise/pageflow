module PageflowScrolled
  # @api private
  class SectionsFragment < Fragment
    def self.kind
      nil
    end

    def copy_from(entry:, sections:)
      SectionsCopy
        .new(source_entry: entry, destination_entry: library.entry)
        .perform(sections, chapter:)
    end

    def copy_to(entry:, chapter:)
      SectionsCopy
        .new(source_entry: library.entry, destination_entry: entry)
        .perform(self.chapter.sections, chapter:)
    end
  end
end
