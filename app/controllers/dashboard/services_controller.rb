module Dashboard
  class ServicesController < BaseController
    before_action :set_service, only: %i[edit update]

    def index
      @services = @business.services
    end

    def new
      @service = @business.services.new(duration_minutes: 30)
    end

    def create
      @service = @business.services.new(service_params)
      if @service.save
        @business.staff_members.active.each { |s| s.staff_services.find_or_create_by!(service: @service) }
        redirect_to dashboard_services_path, notice: "Leistung gespeichert."
      else
        render :new, status: :unprocessable_content
      end
    end

    def edit
    end

    def update
      if @service.update(service_params)
        redirect_to dashboard_services_path, notice: "Leistung aktualisiert."
      else
        render :edit, status: :unprocessable_content
      end
    end

    private
      def set_service = @service = @business.services.find(params[:id])

      def service_params
        params.require(:service).permit(:name, :description, :duration_minutes, :buffer_minutes, :price_euros, :active)
      end
  end
end
