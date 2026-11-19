require 'spec_helper'

module Pageflow
  describe '#theme_customizations' do
    before do
      TestPaperclipProcessor.reset
    end

    it 'allows overriding theme options' do
      pageflow_configure do |config|
        rainbow_entry_type = TestEntryType.register(config, name: 'rainbow')

        config.for_entry_type(rainbow_entry_type) do |c|
          c.themes.register('dark', colors: {accent: '#f00', surface: '#000'})
        end
      end
      site = create(:site)
      entry = create(:published_entry,
                     site:,
                     type_name: 'rainbow',
                     revision_attributes: {theme_name: 'dark'})

      Pageflow.theme_customizations.update(site:,
                                           entry_type_name: 'rainbow',
                                           overrides: {colors: {accent: '#0f0'}})

      expect(entry.theme.options).to match(colors: {accent: '#0f0', surface: '#000'})
    end

    it 'allows previewing overriding theme options in an entry' do
      pageflow_configure do |config|
        rainbow_entry_type = TestEntryType.register(config, name: 'rainbow')

        config.for_entry_type(rainbow_entry_type) do |c|
          c.themes.register('dark', colors: {accent: '#f00', surface: '#000'})
        end
      end
      site = create(:site)
      entry = create(:entry,
                     site:,
                     type_name: 'rainbow',
                     draft_attributes: {theme_name: 'dark'})

      preview_entry =
        Pageflow.theme_customizations.preview(site:,
                                              entry:,
                                              overrides: {colors: {accent: '#0f0'}})

      expect(preview_entry.theme.options).to match(colors: {accent: '#0f0', surface: '#000'})
    end

    it 'does not update customization when previewing' do
      pageflow_configure do |config|
        rainbow_entry_type = TestEntryType.register(config, name: 'rainbow')

        config.for_entry_type(rainbow_entry_type) do |c|
          c.themes.register('dark', colors: {accent: '#f00', surface: '#000'})
        end
      end
      site = create(:site)
      entry = create(:entry,
                     site:,
                     type_name: 'rainbow',
                     draft_attributes: {theme_name: 'dark'})

      Pageflow.theme_customizations.preview(site:,
                                            entry:,
                                            overrides: {colors: {accent: '#0f0'}})

      customization =
        Pageflow.theme_customizations.get(site:,
                                          entry_type_name: 'rainbow')

      expect(customization.overrides).to eq({})
    end

    it 'ignores customization assigned to entry when previewing' do
      pageflow_configure do |config|
        rainbow_entry_type = TestEntryType.register(config, name: 'rainbow')

        config.for_entry_type(rainbow_entry_type) do |c|
          c.themes.register('dark', colors: {accent: '#f00', surface: '#000'})
        end
      end
      site = create(:site)
      theme_customization = ThemeCustomization.create!(site:,
                                                       entry_type_name: 'rainbow',
                                                       overrides: {colors: {surface: '#fff'}})
      entry = create(:entry,
                     site:,
                     type_name: 'rainbow',
                     theme_customization:,
                     draft_attributes: {theme_name: 'dark'})

      preview_entry =
        Pageflow.theme_customizations.preview(site:,
                                              entry:,
                                              overrides: {colors: {accent: '#0f0'}})

      expect(preview_entry.theme.options).to match(colors: {accent: '#0f0', surface: '#000'})
    end

    it 'allows reading overrides' do
      pageflow_configure do |config|
        rainbow_entry_type = TestEntryType.register(config, name: 'rainbow')

        config.for_entry_type(rainbow_entry_type) do |c|
          c.themes.register('dark', colors: {accent: '#f00', surface: '#000'})
        end
      end
      site = create(:site)

      Pageflow.theme_customizations.update(site:,
                                           entry_type_name: 'rainbow',
                                           overrides: {colors: {accent: '#0f0'}})
      customization =
        Pageflow.theme_customizations.get(site:,
                                          entry_type_name: 'rainbow')

      expect(customization.overrides).to match(colors: {accent: '#0f0'})
    end

    it 'returns empty overrides by default' do
      pageflow_configure do |config|
        TestEntryType.register(config, name: 'rainbow')
      end
      site = create(:site)

      customization =
        Pageflow.theme_customizations.get(site:,
                                          entry_type_name: 'rainbow')

      expect(customization.overrides).to eq({})
    end

    it 'is scoped by site' do
      pageflow_configure do |config|
        rainbow_entry_type = TestEntryType.register(config, name: 'rainbow')

        config.for_entry_type(rainbow_entry_type) do |c|
          c.themes.register('dark', colors: {accent: '#f00', surface: '#000'})
        end
      end
      site = create(:site)
      other_site = create(:site)
      entry = create(:published_entry,
                     site:,
                     type_name: 'rainbow',
                     revision_attributes: {theme_name: 'dark'})

      Pageflow.theme_customizations.update(site:,
                                           entry_type_name: 'rainbow',
                                           overrides: {colors: {accent: '#ff0'}})
      Pageflow.theme_customizations.update(site: other_site,
                                           entry_type_name: 'rainbow',
                                           overrides: {colors: {accent: '#0f0'}})

      expect(entry.theme.options).to match(colors: {accent: '#ff0', surface: '#000'})
    end

    it 'uses default customization for entries' do
      pageflow_configure do |config|
        rainbow_entry_type = TestEntryType.register(config, name: 'rainbow')

        config.for_entry_type(rainbow_entry_type) do |c|
          c.themes.register('dark', colors: {accent: '#f00', surface: '#000'})
        end
      end
      site = create(:site)
      entry = create(:published_entry,
                     site:,
                     type_name: 'rainbow',
                     revision_attributes: {theme_name: 'dark'})

      ThemeCustomization.create!(site:,
                                 entry_type_name: 'rainbow',
                                 overrides: {colors: {accent: '#00f'}})
      ThemeCustomization.create!(site:,
                                 entry_type_name: 'rainbow',
                                 default: true,
                                 overrides: {colors: {accent: '#0f0'}})

      expect(entry.theme.options).to match(colors: {accent: '#0f0', surface: '#000'})
    end

    it 'uses customization assigned to published entry' do
      pageflow_configure do |config|
        rainbow_entry_type = TestEntryType.register(config, name: 'rainbow')

        config.for_entry_type(rainbow_entry_type) do |c|
          c.themes.register('dark', colors: {accent: '#f00', surface: '#000'})
        end
      end
      site = create(:site)
      theme_customization = ThemeCustomization.create!(site:,
                                                       entry_type_name: 'rainbow',
                                                       overrides: {colors: {accent: '#00f'}})
      entry = create(:published_entry,
                     site:,
                     type_name: 'rainbow',
                     theme_customization:,
                     revision_attributes: {theme_name: 'dark'})

      Pageflow.theme_customizations.update(site:,
                                           entry_type_name: 'rainbow',
                                           overrides: {colors: {accent: '#0f0'}})

      expect(entry.theme.options).to match(colors: {accent: '#00f', surface: '#000'})
    end

    it 'uses customization assigned to draft entry' do
      pageflow_configure do |config|
        rainbow_entry_type = TestEntryType.register(config, name: 'rainbow')

        config.for_entry_type(rainbow_entry_type) do |c|
          c.themes.register('dark', colors: {accent: '#f00', surface: '#000'})
        end
      end
      site = create(:site)
      theme_customization = ThemeCustomization.create!(site:,
                                                       entry_type_name: 'rainbow',
                                                       overrides: {colors: {accent: '#00f'}})
      entry = create(:draft_entry,
                     site:,
                     type_name: 'rainbow',
                     theme_customization:,
                     revision_attributes: {theme_name: 'dark'})

      expect(entry.theme.options).to match(colors: {accent: '#00f', surface: '#000'})
    end

    it 'gets and updates default customization' do
      pageflow_configure do |config|
        TestEntryType.register(config, name: 'rainbow')
      end
      site = create(:site)

      other = ThemeCustomization.create!(site:,
                                         entry_type_name: 'rainbow',
                                         overrides: {colors: {accent: '#00f'}})
      Pageflow.theme_customizations.update(site:,
                                           entry_type_name: 'rainbow',
                                           overrides: {colors: {accent: '#0f0'}})
      customization = Pageflow.theme_customizations.get(site:,
                                                        entry_type_name: 'rainbow')

      expect(customization.overrides).to eq(colors: {accent: '#0f0'})
      expect(customization).to be_default
      expect(other.reload.overrides).to eq(colors: {accent: '#00f'})
    end

    it 'is scoped by entry type' do
      pageflow_configure do |config|
        rainbow_entry_type = TestEntryType.register(config, name: 'rainbow')
        TestEntryType.register(config, name: 'other')

        config.for_entry_type(rainbow_entry_type) do |c|
          c.themes.register('dark', colors: {accent: '#f00', surface: '#000'})
        end
      end
      entry = create(:published_entry,
                     type_name: 'rainbow',
                     revision_attributes: {theme_name: 'dark'})

      Pageflow.theme_customizations.update(site: entry.site,
                                           entry_type_name: 'other',
                                           overrides: {colors: {accent: '#0f0'}})

      expect(entry.theme.options).to match(colors: {accent: '#f00', surface: '#000'})
    end

    it 'supports transforming overrides via lambda from config' do
      pageflow_configure do |config|
        rainbow_entry_type = TestEntryType.register(config, name: 'rainbow')
        config.for_entry_type(rainbow_entry_type) do |c|
          c.themes.register('dark', colors: {accent: '#f00', surface: '#000'})

          c.transform_theme_customization_overrides = lambda do |overrides, _|
            overrides.except(:colors)
          end
        end
      end
      entry = create(:published_entry,
                     type_name: 'rainbow',
                     revision_attributes: {theme_name: 'dark'})

      Pageflow.theme_customizations.update(site: entry.site,
                                           entry_type_name: 'rainbow',
                                           overrides: {colors: {accent: '#0f0'}})

      expect(entry.theme.options).to match(colors: {accent: '#f00', surface: '#000'})
    end

    it 'passes entry and theme when transforming overrides' do
      transform = double('transform', call: {})
      pageflow_configure do |config|
        rainbow_entry_type = TestEntryType.register(config, name: 'rainbow')
        config.for_entry_type(rainbow_entry_type) do |c|
          c.themes.register('dark')
        end

        config.transform_theme_customization_overrides = transform
      end
      entry = create(:published_entry,
                     type_name: 'rainbow',
                     revision_attributes: {theme_name: 'dark'})

      Pageflow.theme_customizations.update(site: entry.site,
                                           entry_type_name: 'rainbow',
                                           overrides: {colors: {accent: '#0f0'}})
      entry.theme

      expect(transform)
        .to have_received(:call).with({colors: {accent: '#0f0'}},
                                      entry:,
                                      theme: entry.revision.theme)
    end

    it 'passes entry and theme when transforming overrides during preview' do
      transform = double('transform', call: {})
      pageflow_configure do |config|
        rainbow_entry_type = TestEntryType.register(config, name: 'rainbow')
        config.for_entry_type(rainbow_entry_type) do |c|
          c.themes.register('dark')
        end

        config.transform_theme_customization_overrides = transform
      end
      entry = create(:entry,
                     type_name: 'rainbow',
                     draft_attributes: {theme_name: 'dark'})

      Pageflow.theme_customizations.preview(site: entry.site,
                                            entry:,
                                            overrides: {colors: {accent: '#0f0'}})

      expect(transform)
        .to have_received(:call).with({colors: {accent: '#0f0'}},
                                      entry: kind_of(PublishedEntry),
                                      theme: entry.draft.theme)
    end

    it 'scopes lambda to transform overrides to entry type' do
      pageflow_configure do |config|
        rainbow_entry_type = TestEntryType.register(config, name: 'rainbow')
        other_entry_type = TestEntryType.register(config, name: 'other')

        config.for_entry_type(rainbow_entry_type) do |c|
          c.themes.register('dark', colors: {accent: '#f00', surface: '#000'})
        end

        config.for_entry_type(other_entry_type) do |c|
          c.transform_theme_customization_overrides = lambda do |overrides, _|
            overrides.except(:colors)
          end
        end
      end
      entry = create(:published_entry,
                     type_name: 'rainbow',
                     revision_attributes: {theme_name: 'dark'})

      Pageflow.theme_customizations.update(site: entry.site,
                                           entry_type_name: 'rainbow',
                                           overrides: {colors: {accent: '#0f0'}})

      expect(entry.theme.options).to match(colors: {accent: '#0f0', surface: '#000'})
    end

    it 'allows uploading and processing theme files', unstub_paperclip: true do
      Paperclip.register_processor(:test, TestPaperclipProcessor)
      pageflow_configure do |config|
        TestEntryType.register(config,
                               name: 'rainbow',
                               theme_files: {
                                 logo: {
                                   styles: {small: {processors: [:test], custom: :option}},
                                   content_type: %r{\Aimage/.*\Z}
                                 }
                               })
      end
      entry = create(:published_entry, type_name: 'rainbow')

      file = Pageflow.theme_customizations.upload_file(site: entry.site,
                                                       entry_type_name: 'rainbow',
                                                       type_name: 'logo',
                                                       attachment: fixture_file_upload('image.png'))
      Pageflow.theme_customizations.update(site: entry.site,
                                           entry_type_name: 'rainbow',
                                           file_ids: {inverted_logo: file.id})

      expect(TestPaperclipProcessor.invoked_with_options)
        .to include(hash_including(custom: :option))
      expect(entry.theme.files).to match(inverted_logo: {small: %r{small/image.png}})
    end

    it 'allows including original url, but ignores processing', unstub_paperclip: true do
      pageflow_configure do |config|
        TestEntryType.register(config,
                               name: 'rainbow',
                               theme_files: {
                                 logo: {
                                   styles: {original: {processors: [:test]}},
                                   content_type: %r{\Aimage/.*\Z}
                                 }
                               })
      end
      entry = create(:published_entry, type_name: 'rainbow')

      file = Pageflow.theme_customizations.upload_file(site: entry.site,
                                                       entry_type_name: 'rainbow',
                                                       type_name: 'logo',
                                                       attachment: fixture_file_upload('image.png'))
      Pageflow.theme_customizations.update(site: entry.site,
                                           entry_type_name: 'rainbow',
                                           file_ids: {inverted_logo: file.id})

      expect(TestPaperclipProcessor.invoked_with_options).to be_empty
      expect(entry.theme.files).to match(inverted_logo: {original: %r{original/image.png}})
    end

    it 'allows passing lambda as styles', unstub_paperclip: true do
      Paperclip.register_processor(:test, TestPaperclipProcessor)
      pageflow_configure do |config|
        TestEntryType.register(config,
                               name: 'rainbow',
                               theme_files: {
                                 logo: {
                                   styles: lambda do |file|
                                     {
                                       small: {
                                         processors: [:test],
                                         custom: file.file_name
                                       }
                                     }
                                   end,
                                   content_type: %r{\Aimage/.*\Z}
                                 }
                               })
      end
      entry = create(:published_entry, type_name: 'rainbow')

      file = Pageflow.theme_customizations.upload_file(site: entry.site,
                                                       entry_type_name: 'rainbow',
                                                       type_name: 'logo',
                                                       attachment: fixture_file_upload('image.png'))
      Pageflow.theme_customizations.update(site: entry.site,
                                           entry_type_name: 'rainbow',
                                           file_ids: {inverted_logo: file.id})

      expect(TestPaperclipProcessor.invoked_with_options)
        .to include(hash_including(custom: 'image.png'))
      expect(entry.theme.files).to match(inverted_logo: {small: %r{small/image.png}})
    end

    it 'validates uploads by content type' do
      pageflow_configure do |config|
        TestEntryType.register(config,
                               name: 'rainbow',
                               theme_files: {
                                 sound: {content_type: %r{\Aaudio/.*\Z}}
                               })
      end
      entry = create(:published_entry, type_name: 'rainbow')

      expect {
        Pageflow.theme_customizations.upload_file(site: entry.site,
                                                  entry_type_name: 'rainbow',
                                                  type_name: 'sound',
                                                  attachment: fixture_file_upload('image.png'))
      }.to raise_error(/content type invalid/)
    end

    it 'supports transforming files via lambda from config' do
      pageflow_configure do |config|
        rainbow_entry_type = TestEntryType.register(config,
                                                    name: 'rainbow',
                                                    theme_files: {
                                                      logo: {
                                                        styles: {small: '300x300>'},
                                                        content_type: %r{\Aimage/.*\Z}
                                                      }
                                                    })

        config.for_entry_type(rainbow_entry_type) do |c|
          c.transform_theme_customization_files = lambda do |files, _entry|
            files.except(:inverted_logo)
          end
        end
      end
      entry = create(:published_entry, type_name: 'rainbow')

      file = Pageflow.theme_customizations.upload_file(site: entry.site,
                                                       entry_type_name: 'rainbow',
                                                       type_name: 'logo',
                                                       attachment: fixture_file_upload('image.png'))
      Pageflow.theme_customizations.update(site: entry.site,
                                           entry_type_name: 'rainbow',
                                           file_ids: {logo: file.id,
                                                      inverted_logo: file.id})

      expect(entry.theme.files).to match(logo: {small: %r{small/image.png}})
    end

    it 'passes entry and theme when transforming files' do
      transform = double('transform', call: {})
      pageflow_configure do |config|
        TestEntryType.register(config,
                               name: 'rainbow',
                               theme_files: {
                                 logo: {
                                   styles: {small: '300x300>'},
                                   content_type: %r{\Aimage/.*\Z}
                                 }
                               })

        config.transform_theme_customization_files = transform
      end
      entry = create(:published_entry, type_name: 'rainbow')

      file = Pageflow.theme_customizations.upload_file(site: entry.site,
                                                       entry_type_name: 'rainbow',
                                                       type_name: 'logo',
                                                       attachment: fixture_file_upload('image.png'))
      Pageflow.theme_customizations.update(site: entry.site,
                                           entry_type_name: 'rainbow',
                                           file_ids: {inverted_logo: file.id})

      entry.theme.files

      expect(transform)
        .to have_received(:call).with({
                                        inverted_logo: {
                                          small: %r{small/image.png}
                                        }
                                      },
                                      entry:,
                                      theme: entry.revision.theme)
    end

    it 'allows reading urls of uploaded file from upload return value' do
      pageflow_configure do |config|
        TestEntryType.register(config,
                               name: 'rainbow',
                               theme_files: {
                                 logo: {
                                   styles: {original: {}, small: '300x300>'},
                                   content_type: %r{\Aimage/.*\Z}
                                 }
                               })
      end
      entry = create(:published_entry, type_name: 'rainbow')

      file = Pageflow.theme_customizations.upload_file(site: entry.site,
                                                       entry_type_name: 'rainbow',
                                                       type_name: 'logo',
                                                       attachment: fixture_file_upload('image.png'))

      expect(file.urls[:original]).to match(%r{original/image.png})
      expect(file.urls[:small]).to match(%r{small/image.png})
    end

    it 'allows reading name and urls of uploaded file from theme customization' do
      pageflow_configure do |config|
        TestEntryType.register(config,
                               name: 'rainbow',
                               theme_files: {
                                 logo: {
                                   styles: {original: {}, small: '300x300>'},
                                   content_type: %r{\Aimage/.*\Z}
                                 }
                               })
      end
      entry = create(:published_entry, type_name: 'rainbow')

      file = Pageflow.theme_customizations.upload_file(site: entry.site,
                                                       entry_type_name: 'rainbow',
                                                       type_name: 'logo',
                                                       attachment: fixture_file_upload('image.png'))
      Pageflow.theme_customizations.update(site: entry.site,
                                           entry_type_name: 'rainbow',
                                           file_ids: {inverted_logo: file.id})
      customization = Pageflow.theme_customizations.get(site: entry.site,
                                                        entry_type_name: 'rainbow')

      expect(customization.selected_files[:inverted_logo].file_name).to eq('image.png')
      expect(customization.selected_files[:inverted_logo].urls[:original])
        .to match(%r{original/image.png})
      expect(customization.selected_files[:inverted_logo].urls[:small])
        .to match(%r{small/image.png})
    end

    it 'does not create customization when uploading file' do
      pageflow_configure do |config|
        TestEntryType.register(config,
                               name: 'rainbow',
                               theme_files: {
                                 logo: {content_type: %r{\Aimage/.*\Z}}
                               })
      end
      site = create(:site)

      expect {
        Pageflow.theme_customizations.upload_file(site:,
                                                  entry_type_name: 'rainbow',
                                                  type_name: 'logo',
                                                  attachment: fixture_file_upload('image.png'))
      }.not_to change(ThemeCustomization, :count)
    end

    it 'ignores selected files uploaded for other site' do
      pageflow_configure do |config|
        TestEntryType.register(config,
                               name: 'rainbow',
                               theme_files: {
                                 logo: {
                                   styles: {original: {}},
                                   content_type: %r{\Aimage/.*\Z}
                                 }
                               })
      end
      entry = create(:published_entry, type_name: 'rainbow')
      other_site = create(:site)

      file = Pageflow.theme_customizations.upload_file(site: other_site,
                                                       entry_type_name: 'rainbow',
                                                       type_name: 'logo',
                                                       attachment: fixture_file_upload('image.png'))
      Pageflow.theme_customizations.update(site: entry.site,
                                           entry_type_name: 'rainbow',
                                           file_ids: {logo: file.id})

      expect(entry.theme.files).to eq({})
    end

    it 'ignores selected files uploaded for other entry type' do
      pageflow_configure do |config|
        TestEntryType.register(config,
                               name: 'rainbow',
                               theme_files: {
                                 logo: {
                                   styles: {original: {}},
                                   content_type: %r{\Aimage/.*\Z}
                                 }
                               })
        TestEntryType.register(config,
                               name: 'other',
                               theme_files: {
                                 logo: {
                                   styles: {original: {}},
                                   content_type: %r{\Aimage/.*\Z}
                                 }
                               })
      end
      entry = create(:published_entry, type_name: 'rainbow')

      file = Pageflow.theme_customizations.upload_file(site: entry.site,
                                                       entry_type_name: 'other',
                                                       type_name: 'logo',
                                                       attachment: fixture_file_upload('image.png'))
      Pageflow.theme_customizations.update(site: entry.site,
                                           entry_type_name: 'rainbow',
                                           file_ids: {logo: file.id})

      expect(entry.theme.files).to eq({})
    end

    it 'deep merges hash default options into theme options' do
      pageflow_configure do |config|
        rainbow_entry_type = TestEntryType.register(config, name: 'rainbow')

        config.for_entry_type(rainbow_entry_type) do |c|
          c.themes.register_default_options(colors: {accent: '#default', surface: '#fff'})
          c.themes.register('dark')
        end
      end
      entry = create(:published_entry,
                     type_name: 'rainbow',
                     revision_attributes: {theme_name: 'dark'})

      expect(entry.theme.options).to match(colors: {accent: '#default', surface: '#fff'})
    end

    it 'lets theme options override hash defaults' do
      pageflow_configure do |config|
        rainbow_entry_type = TestEntryType.register(config, name: 'rainbow')

        config.for_entry_type(rainbow_entry_type) do |c|
          c.themes.register_default_options(colors: {accent: '#default', surface: '#fff'})
          c.themes.register('dark', colors: {accent: '#f00'})
        end
      end
      entry = create(:published_entry,
                     type_name: 'rainbow',
                     revision_attributes: {theme_name: 'dark'})

      expect(entry.theme.options).to match(colors: {accent: '#f00', surface: '#fff'})
    end

    it 'allows site customizations to override default options' do
      pageflow_configure do |config|
        rainbow_entry_type = TestEntryType.register(config, name: 'rainbow')

        config.for_entry_type(rainbow_entry_type) do |c|
          c.themes.register_default_options(colors: {surface: '#fff'})
          c.themes.register('dark', colors: {accent: '#f00'})
        end
      end
      site = create(:site)
      entry = create(:published_entry,
                     site:,
                     type_name: 'rainbow',
                     revision_attributes: {theme_name: 'dark'})

      Pageflow.theme_customizations.update(site:,
                                           entry_type_name: 'rainbow',
                                           overrides: {colors: {accent: '#0f0'}})

      expect(entry.theme.options).to match(colors: {accent: '#0f0', surface: '#fff'})
    end

    it 'accumulates multiple register_default_options calls' do
      pageflow_configure do |config|
        rainbow_entry_type = TestEntryType.register(config, name: 'rainbow')

        config.for_entry_type(rainbow_entry_type) do |c|
          c.themes.register_default_options(colors: {accent: '#default'})
          c.themes.register_default_options(typography: {base: {fontSize: '16px'}})
          c.themes.register('dark')
        end
      end
      entry = create(:published_entry,
                     type_name: 'rainbow',
                     revision_attributes: {theme_name: 'dark'})

      expect(entry.theme.options).to match(
        colors: {accent: '#default'},
        typography: {base: {fontSize: '16px'}}
      )
    end

    it 'supports transform for conditional defaults' do
      pageflow_configure do |config|
        rainbow_entry_type = TestEntryType.register(config, name: 'rainbow')

        config.for_entry_type(rainbow_entry_type) do |c|
          c.themes.register_options_transform(lambda { |options, **|
            if options[:colors].blank?
              options.deep_merge(colors: {accent: '#default'})
            else
              options
            end
          })
          c.themes.register('dark', colors: {accent: '#f00'})
        end
      end
      entry = create(:published_entry,
                     type_name: 'rainbow',
                     revision_attributes: {theme_name: 'dark'})

      expect(entry.theme.options).to match(colors: {accent: '#f00'})
    end

    it 'lets transform skip defaults based on other theme option' do
      pageflow_configure do |config|
        rainbow_entry_type = TestEntryType.register(config, name: 'rainbow')

        config.for_entry_type(rainbow_entry_type) do |c|
          c.themes.register_options_transform(lambda { |options, **|
            if options[:custom_scale].blank?
              options.deep_merge(scale: {small: '1em', large: '2em'})
            else
              options
            end
          })
          c.themes.register('default')
          c.themes.register('custom', custom_scale: true, scale: {small: '10px'})
        end
      end
      default_entry = create(:published_entry,
                             type_name: 'rainbow',
                             revision_attributes: {theme_name: 'default'})
      custom_entry = create(:published_entry,
                            type_name: 'rainbow',
                            revision_attributes: {theme_name: 'custom'})

      expect(default_entry.theme.options).to match(scale: {small: '1em', large: '2em'})
      expect(custom_entry.theme.options).to match(custom_scale: true, scale: {small: '10px'})
    end

    it 'scopes default options by entry type' do
      pageflow_configure do |config|
        rainbow_entry_type = TestEntryType.register(config, name: 'rainbow')
        other_entry_type = TestEntryType.register(config, name: 'other')

        config.for_entry_type(rainbow_entry_type) do |c|
          c.themes.register('dark', colors: {accent: '#f00'})
        end

        config.for_entry_type(other_entry_type) do |c|
          c.themes.register_default_options(colors: {accent: '#other'})
          c.themes.register('dark')
        end
      end
      entry = create(:published_entry,
                     type_name: 'rainbow',
                     revision_attributes: {theme_name: 'dark'})

      expect(entry.theme.options).to match(colors: {accent: '#f00'})
    end

    it 'lets feature blocks override default options' do
      pageflow_configure do |config|
        rainbow_entry_type = TestEntryType.register(config, name: 'rainbow')

        config.for_entry_type(rainbow_entry_type) do |c|
          c.features.register('legacy_colors') do |feature_config|
            feature_config.themes.register_default_options(colors: {accent: '#legacy'})
          end

          c.themes.register_default_options(colors: {accent: '#new'})
          c.themes.register('dark')
        end
      end
      entry = create(:published_entry,
                     type_name: 'rainbow',
                     with_feature: 'legacy_colors',
                     revision_attributes: {theme_name: 'dark'})

      expect(entry.theme.options).to match(colors: {accent: '#legacy'})
    end

    it 'uses default options when feature is not enabled' do
      pageflow_configure do |config|
        rainbow_entry_type = TestEntryType.register(config, name: 'rainbow')

        config.for_entry_type(rainbow_entry_type) do |c|
          c.features.register('legacy_colors') do |feature_config|
            feature_config.themes.register_default_options(colors: {accent: '#legacy'})
          end

          c.themes.register_default_options(colors: {accent: '#new'})
          c.themes.register('dark')
        end
      end
      entry = create(:published_entry,
                     type_name: 'rainbow',
                     revision_attributes: {theme_name: 'dark'})

      expect(entry.theme.options).to match(colors: {accent: '#new'})
    end

    it 'passes entry to options transforms' do
      transform = double('transform', call: {})
      pageflow_configure do |config|
        rainbow_entry_type = TestEntryType.register(config, name: 'rainbow')

        config.for_entry_type(rainbow_entry_type) do |c|
          c.themes.register_options_transform(transform)
          c.themes.register('dark')
        end
      end
      entry = create(:published_entry,
                     type_name: 'rainbow',
                     revision_attributes: {theme_name: 'dark'})

      entry.theme

      expect(transform)
        .to have_received(:call).with(anything, entry:)
    end

    it 'lets transform use entry to conditionally set defaults' do
      pageflow_configure do |config|
        rainbow_entry_type = TestEntryType.register(config, name: 'rainbow')

        config.for_entry_type(rainbow_entry_type) do |c|
          c.themes.register_default_options(colors: {accent: '#new'})
          c.themes.register_options_transform(lambda { |options, entry:, **|
            if entry.layout_version
              options
            else
              options.deep_merge(colors: {accent: '#legacy'})
            end
          })
          c.themes.register('dark')
        end
      end
      legacy_entry = create(:published_entry,
                            type_name: 'rainbow',
                            revision_attributes: {theme_name: 'dark',
                                                  layout_version: nil})
      new_entry = create(:published_entry,
                         type_name: 'rainbow',
                         revision_attributes: {theme_name: 'dark',
                                               layout_version: 1})

      expect(legacy_entry.theme.options).to match(colors: {accent: '#legacy'})
      expect(new_entry.theme.options).to match(colors: {accent: '#new'})
    end
  end
end
