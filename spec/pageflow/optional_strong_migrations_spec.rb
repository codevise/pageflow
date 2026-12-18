require 'spec_helper'

module Pageflow
  describe OptionalStrongMigrations do
    it 'runs block passed to safety_assured without strong_migrations' do
      migration = Class.new(ActiveRecord::Migration[7.2]) {
        include OptionalStrongMigrations
      }.new

      result = migration.safety_assured { 'result' }

      expect(result).to eq('result')
    end

    it 'delegates to safety_assured of strong_migrations if present' do
      strong_migrations = Module.new do
        def safety_assured
          "assured #{yield}"
        end
      end
      migration_with_strong_migrations = Class.new(ActiveRecord::Migration[7.2]) do
        prepend strong_migrations
      end
      migration = Class.new(migration_with_strong_migrations) {
        include OptionalStrongMigrations
      }.new

      result = migration.safety_assured { 'result' }

      expect(result).to eq('assured result')
    end
  end
end
