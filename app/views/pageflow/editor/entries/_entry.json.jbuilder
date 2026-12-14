json.(entry, :id, :entry_title, :published_until, :slug, :enabled_feature_names,
      :fragment_library)

json.pretty_url pretty_entry_url(entry)

json.default_file_rights entry.account.default_file_rights
json.published(entry.published?)
json.publishable(can?(:publish, entry.to_model))
json.authorizations do
  json.create_fragment_library(can?(:create_fragment_library, entry.to_model))
  json.add_to_fragment_libraries(can?(:add_to_fragment_libraries, entry.to_model))
end
json.password_protected(entry.password_digest.present?)
json.last_published_with_noindex(entry.last_published_with_noindex?)

json.metadata do
  json.(entry,
        :title, :locale, :summary, :credits, :author, :publisher, :keywords, :share_providers,
        :share_url, :share_image_id, :share_image_x, :share_image_y, :configuration,
        :structured_data_type_name)
  json.theme_name entry.theme.name
end
