module Pageflow
  # Apply site wide customizations to themes of a specific entry
  # type. Reads and updates the default customization of a site and
  # entry type. Use {ThemeCustomization} and `Site#theme_customizations`
  # to manage additional named customizations. Uploaded files and
  # previews are scoped to site and entry type and can be used with
  # any customization.
  #
  # @since 15.7
  class ThemeCustomizations
    # Override theme options and files of the default customization
    # for entries of an entry type in a specific site.
    def update(site:, entry_type_name:, overrides: {}, file_ids: {})
      get(site:, entry_type_name:)
        .update!(overrides:, selected_file_ids: file_ids)
    end

    # Construct an entry that uses the given overrides and files in
    # its theme without updating any theme customization.
    #
    # @return [PublishedEntry]
    def preview(site:, entry:, overrides: {}, file_ids: {})
      theme_customization = ThemeCustomization.new(site:,
                                                   entry_type_name: entry.type_name,
                                                   overrides:,
                                                   selected_file_ids: file_ids)

      theme = CustomizedTheme.build(entry: PublishedEntry.new(entry, entry.draft),
                                    theme: entry.draft.theme,
                                    theme_customization:)

      PublishedEntry.new(entry, entry.draft, theme:)
    end

    # Get default customization for entry type and site.
    #
    # @return [ThemeCustomization]
    def get(site:, entry_type_name:)
      ThemeCustomization
        .defaults
        .find_or_initialize_by(site:, entry_type_name:)
    end

    # Upload a file that shall be used to customize a theme. Uploading
    # the file does not result in visible changes. Call [#update] and
    # assign a role via the `file_ids` parameter.
    #
    # @return [ThemeCustomizationFile]
    def upload_file(site:, entry_type_name:, type_name:, attachment:)
      theme_customization_file =
        ThemeCustomizationFile.new(site:, entry_type_name:, type_name:)

      # Assign attachment in separate step to make sure entry type
      # name (which is used to look up Paperclip styles and validation
      # content type) has already been set when Paperclip runs.
      theme_customization_file.attachment = attachment
      theme_customization_file.save!
      theme_customization_file
    end
  end
end
