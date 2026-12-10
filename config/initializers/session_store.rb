# #15 Secure session cookies:
#  - httponly:  JavaScript can't read the cookie (protects against XSS theft)
#  - secure:    only sent over HTTPS in production
#  - same_site: :lax – not sent on cross-site POSTs (extra CSRF protection)
#  - the cookie is encrypted and signed by Rails, so it can't be read or edited
Rails.application.config.session_store :cookie_store,
  key: "_kommvorbei_session",
  httponly: true,
  secure: Rails.env.production?,
  same_site: :lax,
  expire_after: 12.hours
