json.key_format!(camelize: :lower)

json.array!(@libraries) do |library|
  json.id library.id
  json.title library.title(locale: @entry.locale)
  json.can_update can?(:update, library)

  json.collections do
    if library.persisted?
      json.partial!('pageflow_scrolled/entry_json_seed/content_collections',
                    content: library.content)

      scrolled_linked_entries_json_seed(json, library.draft_entry, library.content.content_elements)

      files_json_seed(json, library.draft_entry)
    else
      json.chapters []
      json.sections []
      json.content_elements []
    end
  end
end
