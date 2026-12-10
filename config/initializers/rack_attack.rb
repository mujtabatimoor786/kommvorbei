# #12 Rate limiting (outer layer, before Rails even routes the request).
# Controllers add a second layer with Rails 8's built-in `rate_limit`.
class Rack::Attack
  # Production shares counters via Solid Cache; elsewhere an in-memory store.
  Rack::Attack.cache.store = Rails.env.production? ? Rails.cache : ActiveSupport::Cache::MemoryStore.new

  # Login: per IP and per email (stops password guessing / credential stuffing)
  throttle("logins/ip", limit: 10, period: 3.minutes) do |req|
    req.ip if req.path == "/session" && req.post?
  end
  throttle("logins/email", limit: 5, period: 10.minutes) do |req|
    if req.path == "/session" && req.post?
      req.params["email_address"].to_s.downcase.strip.presence
    end
  end

  # Sign-up and password reset
  throttle("signups/ip", limit: 5, period: 1.hour) { |req| req.ip if req.path == "/signup" && req.post? }
  throttle("password_resets/ip", limit: 5, period: 15.minutes) { |req| req.ip if req.path == "/passwords" && req.post? }

  # Public booking form: stops bots from filling a salon's calendar
  throttle("bookings/ip", limit: 10, period: 10.minutes) do |req|
    req.ip if req.post? && req.path.match?(%r{\A/[a-z0-9-]+/bookings\z})
  end

  # General safety net for everything else
  throttle("requests/ip", limit: 300, period: 5.minutes) { |req| req.ip unless req.path.start_with?("/assets") }

  self.throttled_responder = lambda do |request|
    match = request.env["rack.attack.match_data"] || {}
    retry_after = (match[:period] || 60).to_i
    [ 429, { "content-type" => "text/plain; charset=utf-8", "retry-after" => retry_after.to_s },
     [ "Zu viele Anfragen. Bitte versuche es in ein paar Minuten noch einmal.\n" ] ]
  end
end

# #8 Every throttled request becomes a security event
ActiveSupport::Notifications.subscribe("throttle.rack_attack") do |_name, _start, _finish, _id, payload|
  req = payload[:request]
  SecurityEvent.record(:rate_limited, request: ActionDispatch::Request.new(req.env), rule: req.env["rack.attack.matched"])
end
