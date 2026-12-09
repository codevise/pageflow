module Pageflow
  # File created by an entry import.
  #
  # @api private
  class EntryImportFile < ApplicationRecord
    belongs_to :entry_import
    belongs_to :file, polymorphic: true

    def self.find_reusable_file(entry:, source:, file_type:, source_file_id:)
      joins(:entry_import)
        .where(pageflow_entry_imports: {entry_id: entry.id, source:})
        .find_by(file_type: file_type.model.name, source_file_id:)
        &.file
    end
  end
end
