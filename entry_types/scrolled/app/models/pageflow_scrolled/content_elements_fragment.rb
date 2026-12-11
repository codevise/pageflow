module PageflowScrolled
  # @api private
  class ContentElementsFragment < Fragment
    def self.kind
      'contentElements'
    end

    def copy_from(entry:, content_elements:)
      ContentElementsCopy
        .new(source_entry: entry, destination_entry: library.draft_entry)
        .perform(content_elements,
                 section: chapter.sections.create!(position: 0, configuration: {}))
    end

    def prepare_for(entry:)
      rewrite = FileReferencesRewrite.new(source_entry: library.draft_entry,
                                          destination_entry: entry)

      chapter.content_elements.map do |content_element|
        ContentElement.new(
          type_name: content_element.type_name,
          configuration: rewrite.content_element_configuration(content_element.type_name,
                                                               content_element.configuration)
        )
      end
    end
  end
end
