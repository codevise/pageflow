# Phase 2 of 2: Run only once code that lists theme_customization_id
# in ThemeCustomizationFile.ignored_columns has been deployed.
# Otherwise, processes still running old code fail to save files.
# strong_migrations stops at remove_reference until it is wrapped in
# safety_assured in the copy of this migration.
class RemoveThemeCustomizationFromThemeCustomizationFiles < ActiveRecord::Migration[7.2]
  include Pageflow::OptionalStrongMigrations

  def up
    # Files uploaded by old code after BackfillSiteOfThemeCustomizationFiles
    # ran would otherwise be lost.
    safety_assured do
      execute(<<-SQL)
        UPDATE pageflow_theme_customization_files
        JOIN pageflow_theme_customizations
        ON pageflow_theme_customizations.id = pageflow_theme_customization_files.theme_customization_id
        SET pageflow_theme_customization_files.site_id = pageflow_theme_customizations.site_id,
            pageflow_theme_customization_files.entry_type_name =
              pageflow_theme_customizations.entry_type_name
        WHERE pageflow_theme_customization_files.site_id IS NULL;
      SQL
    end

    remove_reference(:pageflow_theme_customization_files, :theme_customization,
                     index: {name: 'index_pageflow_theme_customization_files_on_customization'})
  end

  def down
    add_reference(:pageflow_theme_customization_files, :theme_customization,
                  index: {name: 'index_pageflow_theme_customization_files_on_customization'})

    execute(<<-SQL)
      UPDATE pageflow_theme_customization_files
      JOIN pageflow_theme_customizations
      ON pageflow_theme_customizations.site_id = pageflow_theme_customization_files.site_id AND
         pageflow_theme_customizations.entry_type_name =
           pageflow_theme_customization_files.entry_type_name
      SET pageflow_theme_customization_files.theme_customization_id =
            pageflow_theme_customizations.id;
    SQL
  end
end
