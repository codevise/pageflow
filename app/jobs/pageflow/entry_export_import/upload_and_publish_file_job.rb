module Pageflow
  module EntryExportImport
    # Uploads a file attachment associated with an ReusableFile
    # and publishes the file afterwards
    class UploadAndPublishFileJob < ApplicationJob
      queue_as :file_upload

      def perform(reusable_file, exported_id, archive_file_name)
        archive = ZipArchive.new(archive_file_name)

        reusable_file.attachments_for_export.each do |attachment|
          archive_path = AttachmentFiles.archive_path(reusable_file,
                                                      attachment,
                                                      exported_id:)

          archive.extract_to_tempfile(archive_path) do |tempfile|
            AttachmentUpload.store(attachment, tempfile)
          end
        end

        reusable_file.publish!
      end
    end
  end
end
