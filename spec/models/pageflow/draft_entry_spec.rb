require 'spec_helper'

module Pageflow
  describe DraftEntry do
    describe '#translations' do
      it 'returns published entries for translations of entry' do
        entry = create(:entry)
        translation = create(:entry)
        entry.mark_as_translation_of(translation)
        draft_entry = DraftEntry.new(entry)

        result = draft_entry.translations

        expect(result).to all(be_kind_of(PublishedEntry))
        expect(result.map(&:title)).to contain_exactly(entry.title, translation.title)
      end

      it 'allows modifying the entries scope' do
        entry = create(:entry)
        translation = create(:entry, permalink_attributes: {slug: 'some-slug'})
        entry.mark_as_translation_of(translation)
        draft_entry = DraftEntry.new(entry)

        result = draft_entry.translations(-> { preload(:permalink) })

        expect(result[0].entry.association(:permalink).loaded?).to eq(true)
      end

      it 'ignores include_noindex argument' do
        entry = create(:entry)
        translation = create(:entry)
        entry.mark_as_translation_of(translation)
        draft_entry = DraftEntry.new(entry)

        result = draft_entry.translations(include_noindex: true)

        expect(result.map(&:title)).to contain_exactly(entry.title, translation.title)
      end
    end

    describe '#find_files' do
      it 'returns files of given type' do
        entry = create(:entry)
        image_file = create(:image_file)
        entry.draft.image_files << image_file
        draft_entry = DraftEntry.new(entry)

        result = draft_entry.find_files(Pageflow::ImageFile)

        expect(result).to eq([image_file])
      end
    end

    describe '#create_file!' do
      it 'prevents perma_id clashes when called on stale entries' do
        entry = create(:entry)
        draft_entry = DraftEntry.new(Entry.find(entry.id))
        other_draft_entry = DraftEntry.new(Entry.find(entry.id))

        file = draft_entry.create_file!(BuiltInFileType.image, display_name: 'image.jpg')
        other_file = other_draft_entry.create_file!(BuiltInFileType.image,
                                                    display_name: 'image.jpg')

        expect(other_file.perma_id).not_to eq(file.perma_id)
      end

      it 'creates image_file on draft' do
        entry = create(:entry)
        draft_entry = DraftEntry.new(entry)

        draft_entry.create_file!(BuiltInFileType.image, display_name: 'image.jpg')

        expect(entry.draft.reload).to have(1).image_file
      end

      it 'sets usage_id on created image_file' do
        entry = create(:entry)
        draft_entry = DraftEntry.new(entry)

        image_file = draft_entry.create_file!(BuiltInFileType.image, display_name: 'image.jpg')

        expect(image_file.usage_id).to be_present
      end

      it 'stores configuration on file usage' do
        entry = create(:entry)
        draft_entry = DraftEntry.new(entry)

        image_file = draft_entry.create_file!(BuiltInFileType.image,
                                              display_name: 'image.jpg',
                                              configuration: {rights: 'some author'})

        expect(image_file.configuration['rights']).to eq('some author')
      end

      it 'stores passed file name as display name and generates random file name' do
        entry = create(:entry)
        draft_entry = DraftEntry.new(entry)

        image_file = draft_entry.create_file!(BuiltInFileType.image,
                                              display_name: 'image.jpg')

        expect(image_file.display_name).to eq('image.jpg')
        expect(image_file.file_name).to match(/^[a-z0-9]{8}\.jpg$/)
      end

      it 'raises exception if record is invalid' do
        entry = create(:entry)
        draft_entry = DraftEntry.new(entry)

        expect {
          draft_entry.create_file!(BuiltInFileType.image, display_name: nil)
        }.to raise_error(ActiveRecord::RecordInvalid)
      end

      it 'raises exception if foreign key custom attribute references file not ' \
         'used in revision' do
        pageflow_configure do |config|
          TestFileType.register(config,
                                custom_attributes: {
                                  related_image_file_id: {
                                    model: 'Pageflow::ImageFile'
                                  }
                                })
        end
        test_file_type = Pageflow.config.file_types.find_by_model!(TestUploadableFile)

        entry = create(:entry)
        draft_entry = DraftEntry.new(entry)
        image_file = create(:image_file)

        expect {
          draft_entry.create_file!(test_file_type,
                                   display_name: 'image.jpg',
                                   related_image_file_id: image_file.id)
        }.to raise_error(DraftEntry::InvalidForeignKeyCustomAttributeError)
      end

      it 'does not raise exception if foreign key custom attribute references file ' \
         'used in revision' do
        pageflow_configure do |config|
          TestFileType.register(config,
                                custom_attributes: {
                                  related_image_file_id: {
                                    model: 'Pageflow::ImageFile'
                                  }
                                })
        end
        test_file_type = Pageflow.config.file_types.find_by_model!(TestUploadableFile)

        entry = create(:entry)
        draft_entry = DraftEntry.new(entry)
        image_file = create(:image_file, used_in: entry.draft)

        expect {
          draft_entry.create_file!(test_file_type,
                                   display_name: 'image.jpg',
                                   related_image_file_id: image_file.id)
        }.not_to raise_error
      end

      it 'creates generated file without requiring file_name attribute' do
        pageflow_configure do |config|
          TestFileType.register(config, model: Pageflow::TestGeneratedFile)
        end
        test_file_type = Pageflow.config.file_types.find_by_model!(TestGeneratedFile)

        entry = create(:entry)
        draft_entry = DraftEntry.new(entry)

        used_file = draft_entry.create_file!(test_file_type,
                                             url: 'http://example.com/generated')

        expect(used_file.url).to eq('http://example.com/generated')
      end
    end

    describe '#use_file' do
      it 'creates usage for given file' do
        entry = DraftEntry.new(create(:entry))
        other_entry = DraftEntry.new(create(:entry))
        video_file = create(:video_file, used_in: other_entry.draft)

        used_file = other_entry.find_file(VideoFile, video_file.id)
        entry.use_file(used_file)
        video_files = entry.find_files(VideoFile)

        expect(video_files).to include(video_file)
      end

      it 'copies configuration from source usage' do
        entry = DraftEntry.new(create(:entry))
        other_entry = DraftEntry.new(create(:entry))
        file = create(:video_file,
                      used_in: other_entry.draft,
                      with_configuration: {some: 'value'})

        used_file = other_entry.find_file(VideoFile, file.id)
        entry.use_file(used_file)
        new_used_file = entry.find_file(VideoFile, file.id)

        expect(new_used_file.configuration).to eq('some' => 'value')
      end

      it 'copies display name from source usage' do
        entry = DraftEntry.new(create(:entry))
        other_entry = DraftEntry.new(create(:entry))
        used_file = other_entry.create_file!(BuiltInFileType.video,
                                             display_name: 'video.mp4')

        entry.use_file(used_file)
        new_used_file = entry.find_file(VideoFile, used_file.id)

        expect(new_used_file.display_name).to eq('video.mp4')
      end
    end

    describe '#remove_file' do
      it 'removes file from files used by draft' do
        entry = create(:entry)
        image_file = create(:image_file)
        entry.draft.image_files << image_file
        draft_entry = DraftEntry.new(entry)

        draft_entry.remove_file(image_file)

        expect(entry.draft).to have(0).image_files
      end

      it 'removes file if no usages are left' do
        entry = create(:entry)
        image_file = create(:image_file)
        entry.draft.image_files << image_file
        draft_entry = DraftEntry.new(entry)

        expect {
          draft_entry.remove_file(image_file)
        }.to change { ImageFile.count }.by(-1)
      end

      it 'does not remove file from other revisions ' do
        entry = create(:entry)
        other_revision = create(:revision, :published, entry:)
        image_file = create(:image_file)
        other_revision.image_files << image_file
        entry.draft.image_files << image_file
        draft_entry = DraftEntry.new(entry)

        draft_entry.remove_file(image_file)

        expect(other_revision).to have(1).image_file
      end

      it 'keeps file used by other revisions' do
        entry = create(:entry)
        other_revision = create(:revision, :published, entry:)
        image_file = create(:image_file)
        other_revision.image_files << image_file
        entry.draft.image_files << image_file
        draft_entry = DraftEntry.new(entry)

        expect {
          draft_entry.remove_file(image_file)
        }.not_to(change { ImageFile.count })
      end

      it 'removes usages of nested files in draft' do
        entry = create(:entry)
        video_file = create(:video_file, used_in: entry.draft)
        create(:text_track_file, used_in: entry.draft, parent_file: video_file)
        draft_entry = DraftEntry.new(entry)

        draft_entry.remove_file(video_file)

        expect(draft_entry.find_files(TextTrackFile)).to be_empty
      end
    end

    describe '.accessible_by' do
      it 'delegates to Entry.accessible_by' do
        ability = double('Ability')
        action = :read

        allow(Entry).to receive(:accessible_by).and_return([])

        DraftEntry.accessible_by(ability, action)

        expect(Entry).to have_received(:accessible_by).with(ability, action)
      end

      it 'decorates entries with DraftEntry' do
        draft = build_stubbed(:revision)
        entry = build_stubbed(:entry, draft:)

        allow(Entry).to receive(:accessible_by).and_return([entry])

        result = DraftEntry.accessible_by(double('Ability'), :read)

        expect(result.first).to be_a(DraftEntry)
        expect(result.first.entry).to be(entry)
        expect(result.first.draft).to be(draft)
      end
    end
  end
end
