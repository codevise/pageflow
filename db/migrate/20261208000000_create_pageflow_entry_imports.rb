class CreatePageflowEntryImports < ActiveRecord::Migration[7.2]
  def change
    create_table :pageflow_entry_imports do |t|
      t.references :entry, null: false
      t.references :publication
      t.string :source, null: false
      t.integer :source_entry_id, null: false
      t.integer :source_revision_id

      t.timestamps
    end

    create_table :pageflow_entry_import_files do |t|
      t.references :entry_import, null: false
      t.references :file, polymorphic: true, null: false, index: {unique: true}
      t.integer :source_file_id, null: false

      t.timestamps
    end
  end
end
