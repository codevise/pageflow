require 'spec_helper'
require 'rake'

module Pageflow
  describe 'pageflow:fragment_libraries:assign_to_existing_entries' do
    before do
      Rake.application.rake_require 'tasks/fragment_libraries'
      Rake::Task.define_task(:environment)
    end

    it 'assigns all libraries except default to entries of account' do
      account = create(:account)
      create(:entry, :fragment_library, account:)
      library = create(:entry, :fragment_library, account:)
      other_library = create(:entry, :fragment_library, account:)
      entry = create(:entry, account:)

      run_task

      expect(entry.reload.fragment_library_entries).to eq([library, other_library])
    end

    it 'assigns libraries to entry templates of account' do
      account = create(:account)
      entry_template = create(:entry_template, site: account.default_site)
      create(:entry, :fragment_library, account:)
      library = create(:entry, :fragment_library, account:)

      run_task

      expect(entry_template.reload.fragment_library_entries).to eq([library])
    end

    it 'does not assign libraries to libraries' do
      account = create(:account)
      create(:entry, :fragment_library, account:)
      library = create(:entry, :fragment_library, account:)

      run_task

      expect(library.reload.fragment_library_entries).to be_empty
    end

    it 'does not assign libraries of other entry type' do
      pageflow_configure do |config|
        TestEntryType.register(config, name: 'other')
      end
      account = create(:account)
      create(:entry, :fragment_library, account:)
      create(:entry, :fragment_library, account:)
      entry = create(:entry, account:, type_name: 'other')
      entry_template = create(:entry_template, site: account.default_site,
                                               entry_type_name: 'other')

      run_task

      expect(entry.reload.fragment_library_entries).to be_empty
      expect(entry_template.reload.fragment_library_entries).to be_empty
    end

    it 'does not assign libraries of other accounts' do
      create(:entry, :fragment_library)
      create(:entry, :fragment_library)
      entry = create(:entry)

      run_task

      expect(entry.reload.fragment_library_entries).to be_empty
    end

    it 'keeps existing assignments' do
      account = create(:account)
      create(:entry, :fragment_library, account:)
      entry = create(:entry, account:)
      library = create(:entry, :fragment_library, account:, assigned_to: entry)

      run_task

      expect(entry.reload.fragment_library_entries).to eq([library])
    end

    def run_task
      task = Rake.application['pageflow:fragment_libraries:assign_to_existing_entries']
      task.reenable
      task.invoke
    end
  end
end
