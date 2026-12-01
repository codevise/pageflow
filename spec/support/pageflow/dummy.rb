require 'pageflow/dummy/app'

module Pageflow
  module Dummy
    def self.setup
      # In development, Bundler requires factory_bot_rails, which loads
      # factories referencing models before pageflow:install has
      # configured Pageflow, and generating the app fails.
      ENV['RAILS_ENV'] ||= 'test'
      App.new.generate
    end
  end
end
