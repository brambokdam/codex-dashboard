require_relative "boot"

require "rails/all"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module CodexDashboard
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Rails dependencies that use filesystem globs interpret square brackets in
    # the repository path as patterns. Local development can point at a symlink
    # without brackets; production does not need this override.
    config.root = Pathname(ENV.fetch("CODEX_DASHBOARD_ROOT", Rails.root.to_s))

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")
  end
end
