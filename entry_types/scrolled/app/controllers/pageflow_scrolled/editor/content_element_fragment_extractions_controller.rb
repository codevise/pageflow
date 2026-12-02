module PageflowScrolled
  module Editor
    # @api private
    class ContentElementFragmentExtractionsController < ActionController::Base
      include Pageflow::EditorController

      before_action do
        head :not_found unless @entry.feature_state('fragments')
      end

      def create
        library = FragmentLibrary.for_extraction(account: @entry.account,
                                                 library_id: params[:library_id],
                                                 new_library_title: params[:new_library_title])

        authorize!(:update, library)
        library.content_elements_fragments.extract_from(entry: @entry,
                                                        content_elements: find_content_elements,
                                                        title: params[:title],
                                                        category: params[:category])

        head :created
      rescue ActiveRecord::RecordNotFound
        head :not_found
      end

      private

      def find_content_elements
        ids = Array(params[:content_element_ids]).map(&:to_i).uniq
        content_elements = ContentElement.all_for_revision(@entry.draft).where(id: ids).to_a

        raise ActiveRecord::RecordNotFound if ids.empty? || content_elements.size < ids.size

        content_elements
      end
    end
  end
end
