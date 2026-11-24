module Pageflow
  module Dom
    module Admin
      # @api private
      class Page < Domino
        selector 'body.active_admin'

        attribute :title

        def has_signed_in_user?
          page.has_css?('#current_user')
        end

        def self.sign_out
          visit '/admin/logout'
        end

        def self.sign_in(options)
          return if attempt_sign_in(options)

          raise 'Expected to find sign in flash message.'
        end

        def self.sign_in_as(role, options = {})
          email = "#{role}@example.com"
          password = '!Pass123'
          user = FactoryBot.create(:user, options.reverse_merge(email:, password:))

          if role.to_sym == :admin
            user.admin = true
            user.save
          else
            FactoryBot.create(:membership, user:, role:, entity: options[:on])
          end

          sign_in(email:, password:)

          user
        end

        def self.accessible_with?(options)
          sign_out
          attempt_sign_in(options)
        end

        def self.attempt_sign_in(options)
          visit '/admin/login'
          SignInForm.find!.submit_with(options)

          page.has_content?(I18n.t('devise.sessions.signed_in'))
        end
      end
    end
  end
end
