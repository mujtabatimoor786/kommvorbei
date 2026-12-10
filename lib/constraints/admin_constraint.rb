# #9 Lock down admin routes – layer 1 (routing).
# For anyone who isn't a logged-in platform admin, /admin/* simply does not
# exist: they get a plain 404, so attackers can't even confirm it's there.
# Layer 2 is Admin::BaseController (checks again on every request).
module Constraints
  class AdminConstraint
    def matches?(request)
      session_id = request.cookie_jar.signed[:session_id]
      user = session_id && Session.includes(:user).find_by(id: session_id)&.user
      allowed = user&.platform_admin? && user.deleted_at.nil?

      SecurityEvent.record(:admin_access_denied, request: request, user: user) unless allowed
      allowed
    end
  end
end
