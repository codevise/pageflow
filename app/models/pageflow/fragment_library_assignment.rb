module Pageflow
  # @api private
  class FragmentLibraryAssignment < ApplicationRecord
    belongs_to :subject, polymorphic: true
    belongs_to :library_entry, class_name: 'Pageflow::Entry'

    validate :library_entry_is_library_of_same_account
    validate :subject_is_not_library

    private

    def library_entry_is_library_of_same_account
      return if library_entry&.fragment_library? &&
                library_entry.account_id == subject&.account&.id

      errors.add(:library_entry, :invalid)
    end

    def subject_is_not_library
      errors.add(:subject, :invalid) if subject.try(:fragment_library?)
    end
  end
end
