# #7 Protect against XSS + #14 security headers.
#
# Content-Security-Policy tells the browser which sources may run scripts,
# load styles, fonts and images. Even if an attacker managed to inject a
# <script> tag, the browser would refuse to run it (no 'unsafe-inline').
# Rails also HTML-escapes everything printed with <%= %> by default.
Rails.application.configure do
  config.content_security_policy do |policy|
    policy.default_src :self
    policy.base_uri    :self
    policy.font_src    :self, "https://fonts.gstatic.com"
    policy.img_src     :self, :data, :blob
    policy.object_src  :none
    policy.script_src  :self
    policy.style_src   :self, "https://fonts.googleapis.com"
    policy.connect_src :self
    policy.frame_src   :none
    policy.frame_ancestors :none
    policy.form_action :self
    policy.upgrade_insecure_requests if Rails.env.production?
    # Report violations so attacks show up in the logs (#8)
    policy.report_uri "/csp-violation-report"
  end

  # Nonces let importmap's own inline <script> run, nothing else.
  config.content_security_policy_nonce_generator = ->(request) { SecureRandom.base64(16) }
  config.content_security_policy_nonce_directives = %w[script-src style-src]
  config.content_security_policy_nonce_auto = true
end
