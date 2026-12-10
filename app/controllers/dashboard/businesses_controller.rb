module Dashboard
  class BusinessesController < BaseController
    def edit
    end

    def update
      if @business.update(business_params)
        redirect_to edit_dashboard_business_path, notice: "Einstellungen gespeichert."
      else
        if @business.errors[:logo].any?
          SecurityEvent.record(:upload_rejected, request: request, user: Current.user,
                               content_type: @business.logo.blob&.content_type, byte_size: @business.logo.blob&.byte_size)
        end
        render :edit, status: :unprocessable_content
      end
    end

    private
      def business_params
        params.require(:business).permit(:name, :description, :phone, :email, :street, :postal_code, :city,
                                         :min_notice_minutes, :max_advance_days, :cancellation_deadline_hours,
                                         :legal_name, :legal_representative, :register_entry, :vat_id, :logo)
      end
  end
end
