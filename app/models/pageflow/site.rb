module Pageflow
  class Site < ApplicationRecord # rubocop:todo Style/Documentation
    include TranslatedAttributes

    belongs_to :account
    belongs_to :custom_404_entry, class_name: 'Entry', optional: true

    has_many :entry_templates, dependent: :destroy
    has_many :entries
    has_many :theme_customization_files
    has_many :theme_customizations
    has_many :permalink_directories, -> { order('path ASC') }

    translated_attributes :imprint_link_label, :imprint_link_url,
                          :copyright_link_label, :copyright_link_url,
                          :privacy_link_url

    scope :with_home_url, -> { where.not(home_url: '') }
    scope :for_request, ->(request) { Pageflow.config.site_request_scope.call(all, request) }

    validates :account, presence: true
    validates_inclusion_of :cutoff_mode_name, in: :available_cutoff_mode_names, allow_blank: true
    validate :custom_404_entry_belongs_to_same_site

    delegate :enabled_feature_names, to: :account

    def home_url
      url = super.to_s.strip
      return url if url.empty? || url.match?(%r{\A(/|https?://)}i)

      "https://#{url}"
    end

    def legal_info(locale:)
      LegalInfo.new(self, locale)
    end

    def display_name
      name.presence || I18n.t('pageflow.admin.sites.default_name')
    end

    def name_with_account_prefix
      [account.name, name].compact.join(' - ')
    end

    def host
      Pageflow.config.site_url_options_for(self)&.dig(:host)
    end

    def display_title
      title.presence || cname_domain.presence
    end

    def cname_domain
      cname.split('.').pop(2).join('.')
    end

    def build_root_permalink_directory
      permalink_directories.build(path: '')
    end

    def root_entry
      return unless root_permalink_directory

      root_permalink_directory.permalinks.find_by_slug('')&.entry
    end

    def root_permalink_directory
      permalink_directories.find_by_path('')
    end

    def first_paged_entry_template
      entry_templates.find_or_initialize_by(entry_type_name: 'paged')
    end

    def existing_and_potential_entry_templates
      entry_type_names = Pageflow.config_for(account).entry_types.map(&:name)

      allowed_existing_entry_templates =
        entry_templates.where(entry_type_name: entry_type_names)

      free_type_names =
        entry_type_names - allowed_existing_entry_templates.map(&:entry_type_name)

      potential_entry_templates = free_type_names.map do |type_name|
        entry_templates.build(entry_type_name: type_name)
      end

      allowed_existing_entry_templates + potential_entry_templates
    end

    # @deprecated Depending on what you need this for, consider
    # scoping your code to an entry type or look at a specific entry's
    # theme name.
    def theme_name
      first_paged_entry_template.theme_name
    end

    def self.ransackable_attributes(_auth_object = nil)
      %w[name]
    end

    def self.ransackable_associations(_auth_object = nil)
      %w[account]
    end

    private

    def available_cutoff_mode_names
      Pageflow.config_for(account).cutoff_modes.names
    end

    def custom_404_entry_belongs_to_same_site
      return unless custom_404_entry.present?

      errors.add(:custom_404_entry, :must_belong_to_same_site) if custom_404_entry.site_id != id
    end
  end
end
