module Pageflow
  # A simplified view of an entry at a given revision. Hides the
  # revision concept and makes revision attributes available along
  # with entry attributes.
  class EntryAtRevision
    include ActiveModel::Conversion

    attr_reader :entry, :revision

    def initialize(entry, revision, theme: nil)
      @entry = entry
      @revision = revision
      @theme = theme
    end

    delegate(:id, :slug,
             :entry_type,
             :account, :site,
             :permalink,
             :feature_state, :enabled_feature_names,
             :edit_lock,
             :password_digest,
             :to_model, :to_key, :to_param, :persisted?, :to_json,
             :first_published_at, :published_until, :published?,
             :last_published_with_noindex?,
             :type_name, :fragment_library,
             :theme_customization,
             to: :entry)

    delegate(:layout_version,
             :title, :summary, :credits,
             :widgets,
             :storylines, :main_storyline_chapters, :chapters, :pages,
             :share_url, :share_image_id, :share_image_x, :share_image_y,
             :share_providers, :active_share_providers,
             :find_files, :find_file, :find_file_by_perma_id,
             :file_folders,
             :image_files, :video_files, :audio_files,
             :locale,
             :author, :publisher, :keywords,
             :published_at,
             :noindex?,
             :comment_threads,
             :configuration,
             :structured_data_type_name,
             to: :revision)

    def resolve_widgets(options = {})
      widgets.resolve(Pageflow.config_for(entry), options)
    end

    def theme
      @theme ||= CustomizedTheme.find(entry: self, theme: revision.theme)
    end

    def legal_info
      @legal_info ||= site.legal_info(locale:)
    end

    def home_button
      HomeButton.new(revision, site)
    end

    def overview_button
      OverviewButton.new(revision)
    end

    def manual_start
      revision.configuration['manual_start']
    end

    def emphasize_chapter_beginning
      revision.configuration['emphasize_chapter_beginning']
    end

    def emphasize_new_pages
      revision.configuration['emphasize_new_pages']
    end

    def self.wrap_all_drafts(entries)
      entries.includes(:draft).map { |entry| new(entry, entry.draft) }
    end
  end
end
