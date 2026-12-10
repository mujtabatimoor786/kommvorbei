require_relative "boot"

require "rails"
# Pick the frameworks you want:
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "active_storage/engine"
require "action_controller/railtie"
require "action_mailer/railtie"
# require "action_mailbox/engine"
# require "action_text/engine"
require "action_view/railtie"
require "action_cable/engine"
require "rails/test_unit/railtie"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Kommvorbei
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    config.time_zone = "Berlin"
    config.i18n.default_locale = :de
    config.i18n.available_locales = %i[de en]

    # #14 Security headers sent with every response
    config.action_dispatch.default_headers = {
      "X-Frame-Options" => "DENY",                       # no clickjacking via <iframe>
      "X-Content-Type-Options" => "nosniff",             # don't guess file types
      "Referrer-Policy" => "strict-origin-when-cross-origin",
      "Cross-Origin-Opener-Policy" => "same-origin",
      "Cross-Origin-Resource-Policy" => "same-origin",
      "X-Permitted-Cross-Domain-Policies" => "none",
      # switch off browser features we never use (camera, mic, location…)
      "Permissions-Policy" => "camera=(), microphone=(), geolocation=(), usb=(), payment=(self), fullscreen=(self)"
    }

    # #12 Rack-level rate limiting (see config/initializers/rack_attack.rb)
    config.middleware.use Rack::Attack

    # #18 uploads: never serve user files inline as HTML/SVG
    config.active_storage.content_types_allowed_inline = %w[image/png image/jpeg image/webp]

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")
  end
end
