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

    def assignable_fragment_library_entries
      Entry.assignable_fragment_libraries(account:, type_name: entry_type.name)
    end

    def assign_fragment_library_entries(ids)
      self.fragment_library_entries = assignable_fragment_library_entries.where(id: ids)
    end
  end
end
