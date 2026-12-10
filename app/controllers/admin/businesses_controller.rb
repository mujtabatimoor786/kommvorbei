module Admin
  class BusinessesController < BaseController
    def index
      @businesses = Business.includes(:owner).order(created_at: :desc).limit(200)
      @recent_events = SecurityEvent.order(created_at: :desc).limit(50)
    end

    # Suspend / reactivate a business (US-49)
    def update
      business = Business.find(params[:id])
      new_status = params.dig(:business, :status).to_s
      return head(:unprocessable_content) unless Business.statuses.key?(new_status)

      business.update!(status: new_status)
      redirect_to admin_root_path, notice: "#{business.name}: #{new_status}"
    end
  end
end
