# Customizing Themes

Pageflow provides a Ruby API which allows customizing themes on a per
site and entry type basis. Note that customization is not theme
specific: All changes will be applied to any theme that is selected
for an entry of the site. So if a user chooses a custom logo or a
custom accent color, it will be used no matter which theme is
selected for an entry.

## Overriding Theme Options

Theme options which have been passed when registering a theme can be
customized:

```
Pageflow.theme_customizations.update(site: some_site,
                                     entry_type_name: 'rainbow',
                                     overrides: {some: 'override'})
```

The provided overrides will be merged deepy into the theme options of
entries with the given type and site:

```
module Rainbow
  class EntriesController < ActionController::Base
    include Pageflow::EntriesControllerEnvHelper

    def show
      @entry = get_published_entry_from_env
      @entry.theme.options[:some] # => 'override'
    end
  end
end
```

Current settings can be read:

```
theme_customization = Pageflow.theme_customizations.get(site: some_site,
                                                        entry_type_name: 'rainbow')
theme_customization.overrides # => {some: 'override'}
```

## Customizing Themes with Uploaded Files

Entry types can declare types of files that can be associated with
theme customizations:

```
def entry_type
  Pageflow::EntryType.new(name: 'rainbow',
                          theme_files: {
                            logo: {
                              content_type: %r{\Aimage/},
                              styles: {medium: '100x100>'}
                            }
                          })
end
```

The `content_type` option, determines what sort of files are
allowed. The `styles` option defines which variants of the file should
be generated. See `styles` option of Paperclip attachments for
supported values. `logo`, in this case, is a freely chosen name which
is called the type name of the theme customization file.

Entry type specific controller code can then use the Ruby API to store
an uploaded file:

```
theme_customization_file = Pageflow.theme_customizations.upload_file(
  site: some_site,
  entry_type_name: 'rainbow',
  type_name: :logo,
  attachment: params[:file]
)
theme_customization_file.file_name # => Name of the originally uploaded file
theme_customization_file.urls[:medium] # => URL to processed file

Pageflow.theme_customizations.update(
  site: some_site,
  entry_type_name: 'rainbow',
  file_ids: {inverted_logo: theme_customization_file.id}
)
```

The `file_ids` options gives the uploaded file a role
(e.g. `:inverted_logo`) in the theme customization. When customizing a
theme, different files of the same type (as declared via the entry
type) can be associated different roles (e.g. inverted logo, normal logo).

The URLs of associated files can be read from the theme of a published
entry:

```
module Rainbow
  class EntriesController < ActionController::Base
    include Pageflow::EntriesControllerEnvHelper

    def show
      @entry = get_published_entry_from_env
      @entry.theme.files[:inverted_logo][:medium] # => URL to processed file
    end
  end
end
```

Again, current settings can be read:

```
theme_customization = Pageflow.theme_customizations.get(site: some_site,
                                                        entry_type_name: 'rainbow')
theme_customization.selected_files[:inverted_logo].file_name
```

## Multiple Customizations

The API above reads and updates the default customization of a site
and entry type. Sites can have additional named customizations:

```
site.theme_customizations.create!(entry_type_name: 'rainbow',
                                  name: 'Campaign',
                                  overrides: {some: 'campaign override'},
                                  selected_file_ids: {inverted_logo: theme_customization_file.id})

site.theme_customizations.defaults # => Default customizations
site.theme_customizations.non_defaults # => Named customizations
```

Entries use the default customization of their site and entry type
unless they reference a named customization:

```
entry.update!(theme_customization: site.theme_customizations.non_defaults.first)
```

Entries lose their reference when they are moved to a different site
or the customization is deleted. They then fall back to the default
customization.

Uploaded files are shared by all customizations of a site and entry
type. Any of them can select a file returned by `upload_file`.

To preview changes to any customization without saving them, pass
its overrides and file ids to `preview`:

```
preview_entry = Pageflow.theme_customizations.preview(
  site: some_site,
  entry: some_entry,
  overrides: {some: 'unsaved override'},
  file_ids: {inverted_logo: theme_customization_file.id}
)
preview_entry.theme.options[:some] # => 'unsaved override'
```
