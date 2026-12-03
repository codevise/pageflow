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
        @libraries = authorized_scope(:read, FragmentLibrary.where(account: @entry.account)).to_a
        default_library = FragmentLibrary.shared_for_account(@entry.account)

        @libraries << default_library unless default_library.persisted?
      end
    end
  end
end
