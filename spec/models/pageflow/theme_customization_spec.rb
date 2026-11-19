require 'spec_helper'

module Pageflow
  describe ThemeCustomization do
    describe '#default' do
      it 'allows only one default per site and entry type' do
        site = create(:site)
        ThemeCustomization.create!(site:, entry_type_name: 'rainbow', default: true)

        theme_customization = ThemeCustomization.new(site:,
                                                     entry_type_name: 'rainbow',
                                                     default: true)

        expect(theme_customization).not_to be_valid
      end

      it 'allows defaults for different sites and entry types' do
        site = create(:site)
        ThemeCustomization.create!(site:, entry_type_name: 'rainbow', default: true)

        expect(ThemeCustomization.new(site:, entry_type_name: 'other', default: true))
          .to be_valid
        expect(ThemeCustomization.new(site: create(:site),
                                      entry_type_name: 'rainbow',
                                      default: true))
          .to be_valid
      end

      it 'allows multiple non-default customizations' do
        site = create(:site)
        ThemeCustomization.create!(site:, entry_type_name: 'rainbow', default: true)
        ThemeCustomization.create!(site:, entry_type_name: 'rainbow', default: false)

        expect(ThemeCustomization.create!(site:, entry_type_name: 'rainbow', default: false))
          .to be_persisted
      end
    end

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
