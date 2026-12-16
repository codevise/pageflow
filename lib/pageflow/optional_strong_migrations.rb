module Pageflow
  # Include in migrations to wrap operations that strong_migrations
  # cannot verify in `safety_assured`. In host applications that do
  # not use strong_migrations, the block is simply run.
  #
  # Copied migrations reference this module. Do not remove it.
  #
  # @since 17.3
  module OptionalStrongMigrations
    def safety_assured(&)
      defined?(super) ? super : yield
    end
  end
end
