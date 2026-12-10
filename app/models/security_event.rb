# #8 Log and monitor suspicious activity.
# Every event is stored in the database AND written to the log with a
# [SECURITY] tag, so a log-monitoring service (e.g. Better Stack, Papertrail,
# Sentry) can alert on it.
class SecurityEvent < ApplicationRecord
  EVENTS = %w[
    login_failed login_succeeded logout
    password_reset_requested password_reset_completed password_reset_invalid_token
    rate_limited admin_access_denied authorization_denied
    invalid_csrf_token webhook_signature_invalid booking_price_tampering
    upload_rejected signup csp_violation
  ].freeze

  belongs_to :user, optional: true

  validates :event, inclusion: { in: EVENTS }

  def self.record(event, request: nil, user: nil, **details)
    create!(
      event: event.to_s,
      user: user,
      ip_address: request&.remote_ip,
      path: request&.path.to_s.first(255),
      user_agent: request&.user_agent.to_s.first(255),
      details: details
    )
    Rails.logger.tagged("SECURITY") do
      Rails.logger.warn({ event: event, user_id: user&.id, ip: request&.remote_ip, path: request&.path, **details }.to_json)
    end
    alert_if_suspicious(event, request)
  rescue StandardError => e
    # Never let logging break the request – but do log that logging failed.
    Rails.logger.error("[SECURITY] could not record #{event}: #{e.class}")
  end

  # Many failed logins from one IP in 10 minutes = probably password guessing.
  def self.alert_if_suspicious(event, request)
    return unless event.to_s == "login_failed" && request

    recent = where(event: "login_failed", ip_address: request.remote_ip).where("created_at > ?", 10.minutes.ago).count
    if recent >= 20
      Rails.logger.tagged("SECURITY", "ALERT") { Rails.logger.error("Possible brute force from #{request.remote_ip}: #{recent} failed logins in 10 min") }
    end
  end
end
