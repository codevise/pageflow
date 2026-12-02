module PageflowScrolled
  module Editor
    # @api private
    class SectionFragmentExtractionsController < ActionController::Base
      include Pageflow::EditorController

      before_action do
        head :not_found unless @entry.feature_state('fragments')
      end

      def create
        library = FragmentLibrary.for_extraction(account: @entry.account,
                                                 library_id: params[:library_id],
                                                 new_library_title: params[:new_library_title])

        authorize!(:update, library)
        library.sections_fragments.extract_from(entry: @entry,
                                                sections: find_sections,
                                                title: params[:title],
                                                category: params[:category])

        head :created
      rescue ActiveRecord::RecordNotFound
        head :not_found
      end

      private

      def find_sections
        ids = Array(params[:section_ids]).map(&:to_i).uniq
        sections = Section.all_for_revision(@entry.draft).where(id: ids).to_a

        raise ActiveRecord::RecordNotFound if ids.empty? || sections.size < ids.size

        sections
      end
    end
  end
end
