# #13 Restrictive CORS.
#
# Browsers block JavaScript on OTHER websites from reading our responses.
# We only open the JSON API (/api/*) – and only to origins listed in
# ALLOWED_ORIGINS (e.g. "https://app.kommvorbei.de"). No wildcards, no cookies.
# The HTML pages and the dashboard are never shared cross-origin.
# (A native mobile app is not a browser and doesn't need CORS at all.)
Rails.application.config.middleware.insert_before 0, Rack::Cors do
  allowed = ENV.fetch("ALLOWED_ORIGINS", Rails.env.production? ? "" : "http://localhost:3000")
               .split(",").map(&:strip).reject(&:empty?)

  if allowed.any?
    allow do
      origins(*allowed)
      resource "/api/*",
        headers: %w[Content-Type Authorization],
        methods: %i[get post options],
        credentials: false,
        max_age: 600
    end
  end
end
