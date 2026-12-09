require 'spec_helper'

module Pageflow
  describe AttachmentUpload do
    describe '.store' do
      it 'stores io as attachment' do
        image_file = create(:image_file,
                            state: 'uploading',
                            attachment: nil,
                            file_name: 'image.jpg')

        File.open(Engine.root.join('spec', 'fixtures', 'image.jpg')) do |io|
          AttachmentUpload.store(image_file.attachment, io)
        end

        expect(image_file.attachment.exists?).to eq(true)
      end

      it 'keeps file name of record' do
        image_file = create(:image_file,
                            state: 'uploading',
                            attachment: nil,
                            file_name: 'original.jpg')

        Tempfile.create('other') do |tempfile|
          IO.copy_stream(Engine.root.join('spec', 'fixtures', 'image.jpg'), tempfile)
          tempfile.rewind

          AttachmentUpload.store(image_file.attachment, tempfile)
        end

        expect(image_file.reload.attachment.original_filename).to eq('original.jpg')
        expect(image_file.attachment.exists?).to eq(true)
      end

      it 'does not process styles' do
        image_file = create(:image_file,
                            state: 'uploading',
                            attachment: nil,
                            file_name: 'image.jpg')

        expect(image_file.attachment).not_to receive(:post_process_styles)

        File.open(Engine.root.join('spec', 'fixtures', 'image.jpg')) do |io|
          AttachmentUpload.store(image_file.attachment, io)
        end
      end
    end
  end
end
