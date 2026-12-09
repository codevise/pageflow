module Pageflow
  module EntryExportImport # rubocop:todo Style/Documentation
    extend self

    def export(entry, archive_file_path)
      archive = ZipArchive.new(archive_file_path)
      publication = most_recent_publication(entry)

      archive.add('entry.json', StringIO.new(EntrySerialization.dump(entry, publication).to_json))

      AttachmentFiles.download_and_archive_originals(entry.draft, archive)
      AttachmentFiles.download_and_archive_originals(publication, archive) if publication

      archive.close
    end

    # Import an exported entry. By default a new entry is created in
    # the first account of the creator.
    #
    # Pass an existing entry to import the exported revisions into
    # it instead. The exported draft replaces the draft of the
    # entry. Pass a source to record the import. Later imports into
    # the same entry from the same source then reuse files instead
    # of uploading and processing them again.
    def import(archive_file_path, creator:, entry: nil, source: nil)
      archive = ZipArchive.new(archive_file_path)
      file_mappings = FileMappings.new

      entry = extract_entry(archive, creator, entry, source, file_mappings)
      AttachmentFiles.extract_and_upload_originals(file_mappings.new_files,
                                                   archive,
                                                   file_mappings)
      entry
    end

    private

    def extract_entry(archive, creator, entry, source, file_mappings)
      archive.extract_to_tempfile('entry.json') do |tempfile|
        EntrySerialization.import(JSON.parse(tempfile.read),
                                  creator:,
                                  account: creator.accounts.first,
                                  entry:,
                                  source:,
                                  file_mappings:)
      end
    end

    def most_recent_publication(entry)
      entry.revisions.publications.first
    end
  end
end
