# #7/#8 The browser reports blocked scripts here (Content-Security-Policy).
# A burst of reports usually means someone is trying to inject code.
class CspReportsController < ActionController::Base
  skip_forgery_protection

  def create
    report = JSON.parse(request.raw_post.to_s.first(10_000)) rescue {}
    details = report.fetch("csp-report", {}).slice("document-uri", "violated-directive", "blocked-uri")
    SecurityEvent.record(:csp_violation, request: request, **details.transform_keys(&:underscore).symbolize_keys)
    head :no_content
  end
end
