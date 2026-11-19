module Pageflow
  # Override theme options and select theme files for an entry type
  # on a per site basis. Each site has at most one default
  # customization per entry type and an arbitrary number of
  # additional named customizations.
  #
  # @since 15.7
  class ThemeCustomization < ApplicationRecord
    belongs_to :site

    has_many :entries, dependent: :nullify

    normalizes :default, with: ->(value) { value || nil }

    validates :default,
              uniqueness: {scope: [:site_id, :entry_type_name]},
              allow_nil: true

    scope :defaults, -> { where(default: true) }
    scope :non_defaults, -> { where(default: nil) }

    serialize :overrides, coder: JSON
    serialize :selected_file_ids, coder: JSON

    # Options that were passed to [ThemeCustomizations#update].
    #
    # @return [Hash<Symbol, Object>]
    def overrides
      super&.deep_symbolize_keys || {}
    end

    # Theme customization files that have been assigned a role via
    # [ThemeCustomizations#update].
    #
    # @return [Hash<Symbol, ThemeCustomizationFile>]
    def selected_files
      selected_file_ids.transform_values { |id|
        selected_files_by_id[id]
      }.compact
    end

    # @api private
    def entry_type
      Pageflow.config.entry_types.find_by_name!(entry_type_name)
    end

    private

    def selected_file_ids
      super&.deep_symbolize_keys || {}
    end

    def selected_files_by_id
      @selected_files_by_id ||=
        site
        .theme_customization_files
        .where(entry_type_name:, id: selected_file_ids.values)
        .index_by(&:id)
    end
  end
end
