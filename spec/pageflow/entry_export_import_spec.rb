require 'spec_helper'
require 'pageflow/entry_export_import'

module Pageflow
  describe EntryExportImport do
    describe '#export' do
      it 'creates zip archive at given path' do
        Dir.mktmpdir do |dir|
          entry = create(:entry)
          archive_file_path = File.join(dir, 'export.zip')

          EntryExportImport.export(entry, archive_file_path)

          expect(Pathname.new(archive_file_path)).to exist
        end
      end
    end

    describe '#import', perform_jobs: true do
      it 'creates entry' do
        Dir.mktmpdir do |dir|
          entry = create(:entry)
          archive_file_path = File.join(dir, 'export.zip')
          user = create(:user, :manager, on: create(:account))

          EntryExportImport.export(entry, archive_file_path)

          expect {
            EntryExportImport.import(archive_file_path, creator: user)
          }.to(change { user.accounts.first.entries.count })
        end
      end

      it 'preserves published revision' do
        Dir.mktmpdir do |dir|
          exported_entry = create(:entry,
                                  :published,
                                  published_revision_attributes: {title: 'My story'})
          archive_file_path = File.join(dir, 'export.zip')
          user = create(:user, :manager, on: create(:account))

          EntryExportImport.export(exported_entry, archive_file_path)
          imported_entry = EntryExportImport.import(archive_file_path, creator: user)

          expect(imported_entry.revisions.publications).to have(1).item
          expect(imported_entry.revisions.publications.first.title).to eq('My story')
        end
      end

      it 'preserves last previously published revision' do
        Dir.mktmpdir do |dir|
          user = create(:user, :manager, on: create(:account))
          exported_entry = create(:entry)
          exported_entry.draft.update(title: 'Version 1')
          exported_entry.publish(creator: user)
          Timecop.freeze(1.day.from_now)
          exported_entry.draft.update(title: 'Version 2')
          exported_entry.publish(creator: user, published_until: 1.day.from_now)
          Timecop.freeze(1.week.from_now)
          archive_file_path = File.join(dir, 'export.zip')

          expect(exported_entry).not_to be_published

          EntryExportImport.export(exported_entry, archive_file_path)
          imported_entry = EntryExportImport.import(archive_file_path, creator: user)

          expect(imported_entry.revisions.publications).to have(1).item
          expect(imported_entry.revisions.publications.first.title).to eq('Version 2')
        end
      end

      it 'restores attachment files in draft' do
        Dir.mktmpdir do |dir|
          exported_entry = create(:entry)
          create(:image_file, used_in: exported_entry.draft)
          archive_file_path = File.join(dir, 'export.zip')
          user = create(:user, :manager, on: create(:account))

          EntryExportImport.export(exported_entry, archive_file_path)
          imported_entry = EntryExportImport.import(archive_file_path, creator: user)

          expect(imported_entry.draft.image_files.first.attachment.exists?).to eq(true)
        end
      end

      it 'restores attachment files in published revision' do
        Dir.mktmpdir do |dir|
          exported_entry = create(:entry, :published)
          create(:image_file, used_in: exported_entry.published_revision)
          archive_file_path = File.join(dir, 'export.zip')
          user = create(:user, :manager, on: create(:account))

          EntryExportImport.export(exported_entry, archive_file_path)
          imported_entry = EntryExportImport.import(archive_file_path, creator: user)

          last_publication = imported_entry.revisions.publications.first
          expect(last_publication.image_files.first.attachment.exists?).to eq(true)
        end
      end

      context 'with existing entry' do
        it 'imports into given entry' do
          exported_entry = create(:entry)
          entry = create(:entry)
          user = create(:user, :manager, on: entry.account)

          result = export_and_import(exported_entry, entry:, creator: user)

          expect(result).to eq(entry)
        end

        it 'replaces draft with exported draft' do
          exported_entry = create(:entry)
          exported_entry.draft.update!(title: 'Exported')
          entry = create(:entry)
          entry.draft.update!(title: 'Old draft')
          user = create(:user, :manager, on: entry.account)

          export_and_import(exported_entry, entry:, creator: user)

          expect(entry.reload.draft.title).to eq('Exported')
          expect(entry.revisions.frozen.map(&:title)).to include('Old draft')
        end

        it 'adds exported publication as unpublished revision' do
          exported_entry = create(:entry,
                                  :published,
                                  published_revision_attributes: {title: 'Exported'})
          entry = create(:entry, :published, published_revision_attributes: {title: 'Old'})
          user = create(:user, :manager, on: entry.account)

          export_and_import(exported_entry, entry:, creator: user)

          expect(entry.reload.published_revision.title).to eq('Old')
          expect(entry.revisions.publications.map(&:title)).to include('Exported')
        end

        it 'fails for entry of different type' do
          pageflow_configure do |config|
            TestEntryType.register(config, name: 'other')
          end

          exported_entry = create(:entry)
          entry = create(:entry, type_name: 'other')
          user = create(:user, :manager, on: entry.account)

          expect {
            export_and_import(exported_entry, entry:, creator: user)
          }.to raise_error(ArgumentError)
        end

        it 'records import with source' do
          exported_entry = create(:entry, :published)
          entry = create(:entry)
          user = create(:user, :manager, on: entry.account)

          export_and_import(exported_entry, entry:, creator: user, source: 'production')

          entry_import = entry.entry_imports.last
          expect(entry_import).to have_attributes(
            source: 'production',
            source_entry_id: exported_entry.id,
            source_revision_id: exported_entry.published_revision.id,
            publication: entry.revisions.publications.first
          )
        end

        it 'reuses files of earlier import from same source' do
          exported_entry = create(:entry)
          exported_file = create(:image_file, used_in: exported_entry.draft)
          entry = create(:entry)
          user = create(:user, :manager, on: entry.account)

          export_and_import(exported_entry, entry:, creator: user, source: 'production')
          first_file = entry.reload.draft.image_files.first
          export_and_import(exported_entry, entry:, creator: user, source: 'production')

          expect(entry.reload.draft.image_files.first).to eq(first_file)
          expect(entry.image_files.count).to eq(1)
          expect(first_file.entry_import_file.source_file_id).to eq(exported_file.id)
        end

        it 'does not upload reused files again' do
          exported_entry = create(:entry)
          create(:image_file, used_in: exported_entry.draft)
          entry = create(:entry)
          user = create(:user, :manager, on: entry.account)

          export_and_import(exported_entry, entry:, creator: user, source: 'production')

          expect_any_instance_of(ImageFile).not_to receive(:publish!)

          export_and_import(exported_entry, entry:, creator: user, source: 'production')
        end

        it 'does not reuse files imported from other source' do
          exported_entry = create(:entry)
          create(:image_file, used_in: exported_entry.draft)
          entry = create(:entry)
          user = create(:user, :manager, on: entry.account)

          export_and_import(exported_entry, entry:, creator: user, source: 'production')
          export_and_import(exported_entry, entry:, creator: user, source: 'other')

          expect(entry.image_files.count).to eq(2)
        end

        it 'does not reuse files imported into other entry' do
          exported_entry = create(:entry)
          create(:image_file, used_in: exported_entry.draft)
          entry = create(:entry)
          other_entry = create(:entry, account: entry.account)
          user = create(:user, :manager, on: entry.account)

          export_and_import(exported_entry, entry: other_entry, creator: user, source: 'production')
          export_and_import(exported_entry, entry:, creator: user, source: 'production')

          expect(entry.reload.draft.image_files.first.entry).to eq(entry)
        end

        it 'creates new file if earlier imported file has been deleted' do
          exported_entry = create(:entry)
          create(:image_file, used_in: exported_entry.draft)
          entry = create(:entry)
          user = create(:user, :manager, on: entry.account)

          export_and_import(exported_entry, entry:, creator: user, source: 'production')
          entry.reload.draft.image_files.first.usages.each(&:destroy)
          entry.image_files.each(&:destroy)
          export_and_import(exported_entry, entry:, creator: user, source: 'production')

          expect(entry.reload.draft.image_files.first.attachment.exists?).to eq(true)
        end

        def export_and_import(exported_entry, **options)
          Dir.mktmpdir do |dir|
            archive_file_path = File.join(dir, 'export.zip')
            EntryExportImport.export(exported_entry, archive_file_path)
            EntryExportImport.import(archive_file_path, **options)
          end
        end
      end
    end
  end
end
