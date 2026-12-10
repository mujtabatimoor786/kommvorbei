# #11 Check the environment before the app starts.
#
# In production the app refuses to boot when a required setting is missing,
# instead of starting half-configured (e.g. without encryption keys).
# Run `bin/security-check` to see the same report on any machine.
module EnvironmentCheck
  REQUIRED_IN_PRODUCTION = %w[
    SECRET_KEY_BASE
    DB_USERNAME
    DB_PASSWORD
    APP_HOSTS
    AR_ENCRYPTION_PRIMARY_KEY
    AR_ENCRYPTION_DETERMINISTIC_KEY
    AR_ENCRYPTION_KEY_DERIVATION_SALT
    STRIPE_SECRET_KEY
    STRIPE_WEBHOOK_SECRET
  ].freeze

  module_function

  def problems(env = ENV, rails_env: Rails.env)
    issues = []
    if rails_env.production?
      missing = REQUIRED_IN_PRODUCTION.select { |key| env[key].to_s.strip.empty? }
      issues << "Missing environment variables: #{missing.join(', ')}" if missing.any?
      issues << "SECRET_KEY_BASE is too short (need 64+ characters)" if env["SECRET_KEY_BASE"].to_s.length.between?(1, 63)
      issues << "STRIPE_SECRET_KEY is a TEST key in production" if env["STRIPE_SECRET_KEY"].to_s.start_with?("sk_test_")
      issues << "DB_SSLMODE must not be 'disable' in production" if env["DB_SSLMODE"] == "disable"
      issues << "RAILS_LOG_LEVEL=debug in production can leak data into logs" if env["RAILS_LOG_LEVEL"] == "debug"
    end
    issues
  end
end

if Rails.env.production? && !ENV["SKIP_ENV_CHECK"] # SKIP_ENV_CHECK only for `assets:precompile` in CI
  issues = EnvironmentCheck.problems
  raise "Refusing to boot – environment check failed:\n  - #{issues.join("\n  - ")}" if issues.any?
end
