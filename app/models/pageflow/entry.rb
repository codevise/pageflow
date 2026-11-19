module Pageflow
  class Entry < ApplicationRecord # rubocop:todo Style/Documentation
    class PasswordMissingError < StandardError
    end

    include FeatureTarget
    include EntryPublicationStates
    include Permalinkable
    include FragmentLibraryAssignee
    include SerializationBlacklist
    include Translatable

    extend FriendlyId

    friendly_id :slug_candidates, use: [:finders, :slugged]

    belongs_to :account, counter_cache: true
    belongs_to :folder, optional: true
    belongs_to :site
    belongs_to :theme_customization, optional: true

    has_many :revisions, -> { order('frozen_at DESC') }

    has_many :chapters, -> { order('pageflow_chapters.position ASC') }, through: :revisions
    has_many :pages, lambda {
                       order('pageflow_chapters.position ASC, pageflow_pages.position ASC')
                     }, through: :chapters

    has_many :memberships, as: :entity, dependent: :destroy
    has_many :users, through: :memberships, class_name: '::User'

    has_many :image_files
    has_many :video_files
    has_many :audio_files

    has_many :imports, class_name: 'Pageflow::FileImport', dependent: :destroy
    has_many :entry_imports, dependent: :destroy

    has_many :comment_thread_reads, dependent: :destroy
    has_one :comment_digest_watermark, dependent: :destroy

    has_one :draft, -> { editable }, class_name: 'Revision', inverse_of: :entry
    has_one :published_revision, -> { published }, class_name: 'Revision', inverse_of: :entry

    has_one :edit_lock, dependent: :destroy

    has_many :assignments_as_fragment_library,
             class_name: 'Pageflow::FragmentLibraryAssignment',
             foreign_key: :library_entry_id,
             dependent: :delete_all

    has_secure_password validations: false

    validates :account, :site, presence: true
    validates :title, presence: true
    validate :entry_type_is_available_for_account
    validate :folder_belongs_to_same_account

    before_validation :reset_theme_customization_of_other_site_or_entry_type

    scope :editing, -> { joins(:edit_lock).merge(Pageflow::EditLock.active) }

    scope :fragment_libraries, -> { where(fragment_library: 'shared').order(:id) }

    scope(:include_account_name,
          lambda do
            joins(:account).select('pageflow_entries.*, pageflow_accounts.name AS account_name')
          end)

    attr_accessor :skip_draft_creation

    after_create unless: :skip_draft_creation do
      create_draft!
      create_default_revision_components
      entry_template.copy_defaults_to(draft)
      entry_template.copy_fragment_libraries_to(self) unless fragment_library?
    end

    def entry_template
      @entry_template ||= site.entry_templates.find_or_initialize_by(
        entry_type_name: type_name
      )
    end

    def entry_type
      Pageflow.config.entry_types.find_by_name!(type_name)
    end

    def assignable_fragment_library_entries
      fragment_library? ? Entry.none : super
    end

    def edit_lock
      super || EditLock::Null.new(self)
    end

    def inherited_feature_state(name)
      account.feature_state(name)
    end

    def publish(options = {}) # rubocop:todo Metrics/AbcSize
      transaction do
        self.first_published_at ||= Time.now
        update_password!(options.slice(:password, :password_protected))

        revisions.depublish_all
        association(:published_revision).reset

        draft.copy(purpose: :publish) do |revision|
          revision.creator = options[:creator]
          revision.frozen_at = Time.now
          revision.published_at = Time.now
          revision.published_until = options[:published_until]
          revision.password_protected = options[:password_protected]
          revision.noindex = !!options[:noindex]
        end
      end
    end

    def snapshot(options)
      transaction do
        draft.copy(purpose: :snapshot) do |revision|
          revision.creator = options[:creator]
          revision.frozen_at = Time.now
          revision.snapshot_type = options.fetch(:type, 'auto')
        end
      end
    end

    def restore(options)
      transaction do
        restored_revision = options.fetch(:revision)
        previous_draft = draft
        previous_draft.update!(frozen_at: Time.now, creator: options[:creator],
                               snapshot_type: 'before_restore')

        new_draft = restored_revision.copy(purpose: :restore) do |revision|
          revision.restored_from = restored_revision
          revision.frozen_at = nil
          revision.snapshot_type = nil
          revision.published_at = nil
          revision.published_until = nil
          revision.password_protected = nil
          revision.noindex = nil
        end

        move_comment_threads(from: previous_draft, to: new_draft)
        new_draft
      end
    end

    def duplicate
      EntryDuplicate.of(self).create!
    end

    def should_generate_new_friendly_id?
      slug.blank? || title_changed?
    end

    def slug_candidates
      [:title, [:title, :id]]
    end

    def default_permalink_slug
      title.to_s.parameterize
    end

    def self.assignable_fragment_libraries(account:, type_name:)
      fragment_libraries.where(account:, type_name:)
    end

    def self.ransackable_attributes(_auth_object = nil)
      %w[title type_name created_at edited_at first_published_at]
    end

    def self.ransackable_associations(_auth_object = nil)
      %w[account published_revision]
    end

    def self.ransackable_scopes(_auth_object = nil)
      [:with_publication_state, :published]
    end

    def blacklist_for_serialization
      [:password_digest, :features_configuration]
    end

    private

    def folder_belongs_to_same_account
      return unless folder.present? && folder.account_id != account_id

      errors.add(:folder,
                 :must_be_same_account)
    end

    def reset_theme_customization_of_other_site_or_entry_type
      return if theme_customization.nil?
      return if theme_customization.site_id == site_id &&
                theme_customization.entry_type_name == type_name

      self.theme_customization = nil
    end

    def entry_type_is_available_for_account
      return if Pageflow.config_for(account).entry_types.map(&:name).include?(type_name)

      errors.add(:type_name, :must_be_available_for_account, type_name:)
    end

    def create_default_revision_components
      Pageflow.config_for(self).revision_components.create_defaults(draft)
    end

    def update_password!(options)
      self.password = options[:password] if options[:password].present?

      if options[:password_protected]
        raise PasswordMissingError if password_digest.blank?
      else
        self.password_digest = nil
      end

      save!
    end

    def move_comment_threads(from:, to:)
      from.comment_threads.update_all(revision_id: to.id)
    end
  end
end
