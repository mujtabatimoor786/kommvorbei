module Admin
  # #9 Lock down admin routes – layer 2 (controller). Even if the routing
  # constraint were removed by mistake, nobody but a platform admin gets in.
  class BaseController < ApplicationController
    layout "dashboard"
    before_action :require_platform_admin

    private
      def require_platform_admin
        return if Current.user&.platform_admin?

        SecurityEvent.record(:admin_access_denied, request: request, user: Current.user)
        raise ActiveRecord::RecordNotFound
      end
  end
end
