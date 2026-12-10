module Api
  module V1
    # Read-only JSON for the future mobile app. Only public data – never
    # customers, notes or bookings. CORS for /api/* is set in config/initializers/cors.rb.
    class BusinessesController < ActionController::API
      include ActionController::RateLimiting
      rate_limit to: 60, within: 1.minute, with: -> { head :too_many_requests }

      def show
        business = Business.active.find_by!(slug: params[:slug].to_s.downcase)
        render json: {
          name: business.name, slug: business.slug, city: business.city, category: business.category,
          services: business.services.bookable.map { |s|
            { id: s.id, name: s.name, duration_minutes: s.duration_minutes, price_cents: s.price_cents, currency: s.currency }
          }
        }
      rescue ActiveRecord::RecordNotFound
        head :not_found
      end
    end
  end
end
