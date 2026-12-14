namespace :pageflow do
  namespace :fragment_libraries do
    desc 'Assign existing fragment libraries to all entries and entry templates of their account'
    task assign_to_existing_entries: :environment do
      Pageflow::Entry
        .where(fragment_library: 'shared')
        .distinct
        .pluck(:account_id, :type_name)
        .each do |account_id, type_name|
          libraries = Pageflow::Entry.assignable_fragment_libraries(account: account_id,
                                                                    type_name:).to_a

          entries = Pageflow::Entry.where(account_id:, type_name:, fragment_library: nil)
          entry_templates = Pageflow::EntryTemplate
                            .joins(:site)
                            .where(pageflow_sites: {account_id:}, entry_type_name: type_name)

          [entries, entry_templates].each do |subjects|
            subjects.includes(:fragment_library_entries).find_each do |subject|
              (libraries - subject.fragment_library_entries).each do |library|
                subject.fragment_library_entries << library
              end
            end
          end
        end
    end
  end
end
