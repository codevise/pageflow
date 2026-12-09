module Pageflow
  # Origin of revisions imported into an entry. Lets later imports
  # from the same source reuse files instead of uploading and
  # processing them again.
  #
  # @api private
  class EntryImport < ApplicationRecord
    belongs_to :entry
    belongs_to :publication, class_name: 'Pageflow::Revision', optional: true

    has_many :files, class_name: 'Pageflow::EntryImportFile', dependent: :delete_all
  end
end
