PageflowScrolled::Engine.routes.draw do
  scope module: 'editor' do
    resources :fragment_libraries, only: [:index] do
      resources :fragments, only: [:update]
    end

    resources :content_element_fragment_extractions, only: [:create]
    resources :content_element_fragment_preparations, only: [:create]
    resources :section_fragment_extractions, only: [:create]
    resources :linkable_entries, only: [:index, :show]
    resources :trash_items, only: [:index, :destroy] do
      member do
        post :restore
      end

      collection do
        delete :empty
      end
    end

    shallow do
      # Legacy path to support editor sessions that span the deploy that
      # introduces the storylines resource above.
      resources :chapters, only: [:create] do
        collection do
          put :order
        end
      end

      resources :storylines, only: [] do
        resources :chapters, only: [:create, :update, :destroy] do
          collection do
            put :order
          end

          resources :section_fragment_insertions, only: [:create]

          resources :sections, only: [:create, :update, :destroy] do
            collection do
              put :order
            end

            member do
              post :duplicate
            end

            resources :content_elements, only: [:create, :update, :destroy] do
              collection do
                put :batch
                put :order
              end
            end
          end
        end
      end
    end
  end
end
