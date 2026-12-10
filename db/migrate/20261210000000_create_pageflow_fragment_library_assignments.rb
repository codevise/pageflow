class CreatePageflowFragmentLibraryAssignments < ActiveRecord::Migration[7.2]
  def change
    create_table :pageflow_fragment_library_assignments do |t|
      t.references :subject, polymorphic: true, null: false, index: false
      t.references :library_entry, null: false, index: true

      t.timestamps
    end

    add_index(:pageflow_fragment_library_assignments,
              [:subject_type, :subject_id, :library_entry_id],
              unique: true,
              name: 'index_pageflow_fragment_library_assignments_on_subject')
  end
end
