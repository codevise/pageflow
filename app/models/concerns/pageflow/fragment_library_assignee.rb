module Pageflow
  # @api private
  module FragmentLibraryAssignee
    extend ActiveSupport::Concern

    included do
      has_many :fragment_library_assignments, as: :subject, dependent: :delete_all
      has_many :fragment_library_entries,
               through: :fragment_library_assignments,
               source: :library_entry
    end
  end
end
