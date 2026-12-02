module PageflowScrolled
  module Editor
    # @api private
    class FragmentsController < ActionController::Base
      include Pageflow::EditorController

      before_action do
        head :not_found unless @entry.feature_state('fragments')
      end

      def update
        library = FragmentLibrary.where(account: @entry.account).find(params[:fragment_library_id])

        authorize!(:update, library)
        library.fragments.find(params[:id]).update(**fragment_attributes)

        head :no_content
      rescue ActiveRecord::RecordNotFound
        head :not_found
      end

      private

      def fragment_attributes
        params.slice(:title, :category).permit(:title, :category).to_h.symbolize_keys
      end
    end
  end
end
