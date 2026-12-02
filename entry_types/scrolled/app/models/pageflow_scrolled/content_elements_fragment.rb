module PageflowScrolled
  # @api private
  class ContentElementsFragment < Fragment
    def self.kind
      'contentElements'
    end

    def copy_from(entry:, content_elements:)
      ContentElementsCopy
        .new(source_entry: entry, destination_entry: library.entry)
        .perform(content_elements,
                 section: chapter.sections.create!(position: 0, configuration: {}))
    end
  end
end
