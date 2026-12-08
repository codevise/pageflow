module Pageflow
  # Store the contents of an IO as original of a file attachment
  # without changing the file name stored in the record.
  #
  # @api private
  module AttachmentUpload
    extend self

    def store(attachment, io)
      attachment.post_processing = false
      attachment.assign(io)

      # Calling `attachment.assign` changes the
      # `<attachment-name>_file_name` attribute based on the name of
      # the io. To prevent `flush_writes` from using these new values
      # when constructing the destination path, we need to undo the
      # attribute changes. Restoring the attributes does not reset
      # the list of files queued for write in the attachment.
      attachment.instance.restore_attributes

      attachment.flush_writes
    end
  end
end
