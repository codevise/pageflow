module Pageflow
  module EntryExportImport
    # @api private
    module EntrySerialization
      extend self

      DEFAULT_REMOVAL_COLUMNS = %w[id updated_at].freeze

      # Turn entry into JSON compatible data structure.
      def dump(entry, publication = nil)
        {
          'page_type_versions' => PageTypeVersions.dump,
          # features_configuration is specifically excluded via `Entry#blacklist_for_serialization`
          # to prevent it from showing up in Active Admin JSON exports.
          # It is included separately as part of the entry export.
          'entry' => entry
                     .as_json(except: [:folder_id, :theme_customization_id,
                                       :password_digest, :users_count])
                     .merge('features_configuration' => entry.features_configuration,
                            'draft' => RevisionSerialization.dump(entry.draft),
                            'last_publication' => dump_publication(publication))
        }
      end

      # Create entry from serialized JSON export or import revisions
      # into the entry passed as `entry` option.
      def import(data, options)
        PageTypeVersions.verify_compatibility!(data['page_type_versions'])

        entry_data = data['entry']
        entry = find_or_create_entry(entry_data, options)
        entry_import = create_entry_import(entry, entry_data, options)

        file_mappings = options.fetch(:file_mappings, FileMappings.new)

        import_draft(entry_data, options, entry, entry_import, file_mappings)
        publication = import_last_publication(entry_data, options, entry,
                                              entry_import, file_mappings)
        entry_import&.update!(publication:)

        entry
      end

      private

      def dump_publication(publication)
        publication && RevisionSerialization.dump(publication)
      end

      def find_or_create_entry(entry_data, options)
        if options[:entry]
          prepare_existing_entry(options[:entry], entry_data, options)
        else
          create_entry(entry_data.except('draft', 'last_publication'), options)
        end
      end

      def prepare_existing_entry(entry, entry_data, options)
        if entry.type_name != entry_data['type_name']
          raise(ArgumentError,
                "Cannot import #{entry_data['type_name']} entry into #{entry.type_name} entry.")
        end

        entry.draft.update!(frozen_at: Time.now,
                            creator: options[:creator],
                            snapshot_type: 'before_import')
        entry.association(:draft).reset
        entry
      end

      def create_entry_import(entry, entry_data, options)
        return unless options[:source]

        entry.entry_imports.create!(source: options[:source],
                                    source_entry_id: entry_data['id'],
                                    source_revision_id: entry_data.dig('last_publication', 'id'))
      end

      def create_entry(data, options)
        entry_data = data.except(*DEFAULT_REMOVAL_COLUMNS)
        entry_data['account_id'] = options[:account].id
        entry_data['site_id'] = options[:account].default_site.id
        Entry.create!(entry_data.merge(skip_draft_creation: true))
      end

      def import_draft(entry_data, options, entry, entry_import, file_mappings)
        RevisionSerialization.import(entry_data['draft'],
                                     entry:,
                                     creator: options[:creator],
                                     entry_import:,
                                     file_mappings:)
      end

      def import_last_publication(entry_data, options, entry, entry_import, file_mappings)
        return unless entry_data['last_publication']

        RevisionSerialization.import(entry_data['last_publication'],
                                     entry:,
                                     creator: options[:creator],
                                     entry_import:,
                                     file_mappings:)
      end
    end
  end
end
