require 'digest'
require 'pageflow/rails_version'

def source_paths
  [File.join(__dir__, 'templates')]
end

# The Gemfile is not required. We'll use the one from the project root instead.

run 'rm Gemfile'

# Setup database.yml to use credentials from env variable.

copy_file('database.yml', 'config/database.yml', force: true)

rails_version_string = Rails::VERSION::STRING.tr!('.', '_')

engine_name = ENV['PAGEFLOW_PLUGIN_ENGINE'].presence || 'pageflow'
checkout_digest = Digest::SHA256.hexdigest(destination_root)[0, 8]
database_prefix = "#{engine_name}-rails-#{rails_version_string}-#{checkout_digest}"

gsub_file('config/database.yml',
          /^  database: /,
          "  database: #{database_prefix}-")

gsub_file('config/environments/test.rb',
          'config.eager_load = ENV["CI"].present?',
          'config.eager_load = ENV["CI"].present? && !ENV["SKIP_EAGER_LOAD"]')

append_to_file('config/application.rb', <<-RUBY)
  if ENV['PAGEFLOW_DB_HOST'].present?
    ActiveRecord::Tasks::DatabaseTasks::LOCAL_HOSTS << ENV['PAGEFLOW_DB_HOST']
  end
RUBY

# Ensure pageflow is required even if it is not listed in plugin Gemfile does
inject_into_file('config/application.rb',
                 "require 'pageflow'\n",
                 after: "Bundler.require(*Rails.groups)\n")

if in_root { File.exist?('app/assets/javascripts/application.js') }
  # Remove requires to missing gems (i.e. turbolinks)
  gsub_file('app/assets/javascripts/application.js', %r{//=.*}, '')
end

# Recreate db. Ignore if it does not exist.

in_root { run('rake db:environment:set db:drop:all', capture: true, abort_on_failure: false) }

rake 'db:create'

# Install Shakapacker

if ENV['PAGEFLOW_INSTALL_SHAKAPACKER'] == 'true'
  # Shakapacker falls back to npm, while generators use yarn
  package_json = JSON.pretty_generate(
    private: true,
    packageManager: "yarn@#{`yarn --version`.strip}"
  )
  create_file('package.json', "#{package_json}\n")

  rake 'shakapacker:install[webpack]'
end

# Install pageflow and the tested engine via their generators.

generate 'pageflow:install', '--force'

# Invoking a generator that does not exist aborts the template, and not
# every plugin engine comes with an install generator.
plugin_engine = ENV['PAGEFLOW_PLUGIN_ENGINE'].presence

if plugin_engine && Rails::Generators.find_by_namespace('install', plugin_engine)
  generate "#{plugin_engine}:install", '--force'
end

# Devise needs default_url_options for generating mails.

inject_into_file('config/environments/test.rb',
                 "  config.action_mailer.default_url_options = {host: 'test.host'}\n",
                 after: "config.action_mailer.delivery_method = :test\n")

# ActiveAdmin does not look for admin definitions inside dummy apps by default.

prepend_to_file('config/initializers/pageflow.rb', <<-RUBY)
  ActiveAdmin.application.load_paths.unshift(Dir[Rails.root.join('app/admin')].first)\n
RUBY

# Adapt default configuration

inject_into_file('config/initializers/pageflow.rb',
                 "require 'pageflow/dummy/config/pageflow'\n",
                 after: "Pageflow.finalize!\n")

# Add required files for test theme

copy_file('test_theme.scss',
          'app/assets/stylesheets/pageflow/themes/test_theme.scss')
copy_file('test_theme_preview.png',
          'app/assets/images/pageflow/themes/test_theme/preview.png')
copy_file('test_theme_preview.png',
          'app/assets/images/pageflow/themes/test_theme/preview_thumbnail.png')

# Add fallback favicon used by browsers to prevent console log warnings

copy_file('favicon.ico', 'public/favicon.ico', force: true)

# Normally theme stylesheets are added to the precompile list
# automatically. Since the test_theme is not yet registered when the
# environment is loaded, we need to add its stylesheet manually.

append_to_file('config/initializers/assets.rb', <<-RUBY)
  Rails.application.config.assets.precompile += %w( pageflow/themes/test_theme.css )
RUBY

# Create database tables for fake hosted files and revision components.

migration_paths = Dir[File.join('db', 'migrate', '*.rb')]
latest_migration = migration_paths.map { |path| File.basename(path).split('_').first.to_i }.max

timestamp = (latest_migration || Time.now.utc.strftime('%Y%m%d%H%M%S').to_i) + 1
[
  'create_test_uploadable_file.rb',
  'create_test_multi_attachment_file.rb',
  'create_test_generated_file.rb',
  'create_test_revision_components.rb',
  'add_custom_fields.rb'
].each_with_index do |migration, index|
  copy_file(
    migration,
    format('db/migrate/%<timestamp>014d_%<name>s', timestamp: timestamp + index, name: migration)
  )
end

rake 'db:migrate'
