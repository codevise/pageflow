module Pageflow
  module EntryExportImport
    # @api private
    class FileMappings
      attr_reader :new_files

      def initialize
        @file_mappings = {}
        @new_files = []
      end

      def find_or_store(exported_file_id, file_type)
        imported_file_id = @file_mappings.dig(file_type.model.name, exported_file_id)

        if imported_file_id.present?
          imported_file_id
        else
          file = yield

          @file_mappings[file_type.model.name] ||= {}
          @file_mappings[file_type.model.name][exported_file_id] = file.id

          file.id
        end
      end

      def track_new_file(file)
        @new_files << file
      end

      def imported_id_for(model_name, exported_id)
        @file_mappings.fetch(model_name)[exported_id]
      end

      def exported_id_for(model_name, imported_id)
        @file_mappings.fetch(model_name).invert[imported_id]
      end
    end
  end
end
