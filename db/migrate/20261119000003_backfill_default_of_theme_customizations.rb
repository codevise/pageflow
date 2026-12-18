# Phase 1 of 2: Run after AddDefaultAndNameToThemeCustomizations and
# before deploying code that only uses default theme customizations.
# Otherwise, existing customizations stop being applied to entries.
class BackfillDefaultOfThemeCustomizations < ActiveRecord::Migration[7.2]
  include Pageflow::OptionalStrongMigrations

  def up
    safety_assured do
      execute(<<-SQL)
        UPDATE pageflow_theme_customizations
        JOIN (
          SELECT MIN(id) AS id
          FROM pageflow_theme_customizations
          GROUP BY site_id, entry_type_name
          HAVING MAX(`default`) IS NULL
        ) AS first_customizations
        ON first_customizations.id = pageflow_theme_customizations.id
        SET pageflow_theme_customizations.`default` = TRUE;
      SQL
    end
  end

  def down; end
end
