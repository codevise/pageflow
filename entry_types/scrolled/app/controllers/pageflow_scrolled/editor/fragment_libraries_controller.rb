module PageflowScrolled
  module Editor
    # @api private
    class FragmentLibrariesController < ActionController::Base
      include Pageflow::EditorController

      helper Pageflow::FilesHelper
      helper PageflowScrolled::LinkedEntriesHelper

      before_action do
        head :not_found unless @entry.feature_state('fragments')
      end

      def index
        @libraries = [
          *authorized_scope(:read, FragmentLibrary.available_for(@entry)),
          FragmentLibrary.suggestion_for(@entry.account)
        ].compact
      end
    end
  end
end
