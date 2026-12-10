module Dashboard
  # #1 Authorization: every dashboard query goes through @business, which is
  # loaded from the LOGGED-IN user's own businesses. Changing an id in the URL
  # to another salon's booking returns 404, never their data.
  class BaseController < ApplicationController
    layout "dashboard"
    before_action :set_business

    private
      def set_business
        @business = Current.user.businesses.first
        redirect_to signup_path, alert: "Lege zuerst deinen Laden an." unless @business
      end

      def zone = ActiveSupport::TimeZone[@business.time_zone]
  end
end
