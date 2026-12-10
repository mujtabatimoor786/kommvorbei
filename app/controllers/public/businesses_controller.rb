module Public
  class BusinessesController < BaseController
    before_action :set_business

    def show
      @services = @business.services.bookable
    end
  end
end
