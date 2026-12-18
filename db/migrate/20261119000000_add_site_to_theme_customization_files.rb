# Phase 1 of 2: Run before deploying code that looks up files by site
# and entry type name. Code that is still running only ignores the new
# columns.
class AddSiteToThemeCustomizationFiles < ActiveRecord::Migration[7.2]
  def change
    add_reference(:pageflow_theme_customization_files, :site)
    add_column(:pageflow_theme_customization_files, :entry_type_name, :string)
  end
end
