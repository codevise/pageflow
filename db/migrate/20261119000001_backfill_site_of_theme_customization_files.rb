# Phase 1 of 2: Run after AddSiteToThemeCustomizationFiles and before
# deploying code that looks up files by site and entry type name.
# Otherwise, already uploaded files disappear from theme
# customizations. Files uploaded by old code before the deploy are
# backfilled by RemoveThemeCustomizationFromThemeCustomizationFiles.
class BackfillSiteOfThemeCustomizationFiles < ActiveRecord::Migration[7.2]
  include Pageflow::OptionalStrongMigrations

  def up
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
  end

  def down; end
end
