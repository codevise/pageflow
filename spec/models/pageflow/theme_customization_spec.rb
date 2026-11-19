require 'spec_helper'

module Pageflow
  describe ThemeCustomization do
    describe '#selected_files' do
      it 'resolves files uploaded for same site and entry type' do
        pageflow_configure do |config|
          TestEntryType.register(config,
                                 name: 'rainbow',
                                 theme_files: {
                                   logo: {content_type: %r{\Aimage/.*\Z}}
                                 })
        end
        site = create(:site)
        file = ThemeCustomizationFile.create!(site:,
                                              entry_type_name: 'rainbow',
                                              type_name: 'logo')

        theme_customizations = Array.new(2) do
          ThemeCustomization.create!(site:,
                                     entry_type_name: 'rainbow',
                                     selected_file_ids: {logo: file.id})
        end

        expect(theme_customizations.map { |tc| tc.selected_files[:logo] }).to eq([file, file])
      end
    end
  end
end
