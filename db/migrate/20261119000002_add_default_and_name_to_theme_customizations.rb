# Phase 1 of 2: Run before deploying code that only uses default theme
# customizations. Code that is still running only ignores the new
# columns.
class AddDefaultAndNameToThemeCustomizations < ActiveRecord::Migration[7.2]
  def up
    add_column(:pageflow_theme_customizations, :default, :boolean)
    add_column(:pageflow_theme_customizations, :name, :string)

    add_index(:pageflow_theme_customizations,
              [:site_id, :entry_type_name, :default],
              unique: true,
              name: 'index_pageflow_theme_customizations_on_default')
  end

  def down
    execute('DELETE FROM pageflow_theme_customizations WHERE `default` IS NULL')

    remove_index(:pageflow_theme_customizations,
                 name: 'index_pageflow_theme_customizations_on_default')
    remove_column(:pageflow_theme_customizations, :name)
    remove_column(:pageflow_theme_customizations, :default)
  end
end
