require 'spec_helper'

module Pageflow
  describe EntryImportFile do
    it 'is destroyed with its file' do
      image_file = create(:image_file)
      entry_import = EntryImport.create!(entry: image_file.entry,
                                         source: 'production',
                                         source_entry_id: 1)
      entry_import.files.create!(file: image_file, source_file_id: 2)

      image_file.destroy

      expect(EntryImportFile.count).to eq(0)
    end
  end
end
