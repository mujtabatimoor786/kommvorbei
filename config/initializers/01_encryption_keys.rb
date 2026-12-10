# #2 / #3 Active Record Encryption keys.
#
# Production: keys MUST come from environment variables (checked at boot by
# 00_environment_check.rb) and are set in config/environments/production.rb.
#
# Development & test: keys are derived from this machine's own
# secret_key_base (tmp/local_secret.txt, git-ignored), so no key is ever
# written into the repository.
unless Rails.env.production?
  generator = ActiveSupport::KeyGenerator.new(Rails.application.secret_key_base, iterations: 1_000)
  encryption = Rails.application.config.active_record.encryption
  encryption.primary_key         ||= generator.generate_key("ar-encryption-primary", 32).unpack1("H*")
  encryption.deterministic_key   ||= generator.generate_key("ar-encryption-deterministic", 32).unpack1("H*")
  encryption.key_derivation_salt ||= generator.generate_key("ar-encryption-salt", 32).unpack1("H*")
  ActiveRecord::Encryption.configure(**encryption.to_h.slice(:primary_key, :deterministic_key, :key_derivation_salt))
end
