# Phase 1 of 2: Run before deploying code that lets entries reference
# theme customizations. Code that is still running only ignores the
# new column.
class AddThemeCustomizationToEntries < ActiveRecord::Migration[7.2]
  def change
    add_reference(:pageflow_entries, :theme_customization)
  end
end
