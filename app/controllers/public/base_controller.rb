module Public
  class BaseController < ApplicationController
    allow_unauthenticated_access
    layout "public"

    private
      def set_business
        # Parameterized lookup (#10) + only active (non-suspended) businesses
        @business = Business.active.find_by!(slug: params[:slug].to_s.downcase)
      end
  end
end
