module Webhooks
  # #19 Verify payments.
  # Stripe calls this URL when a payment succeeds. We never trust the request
  # body by itself:
  #   1. The Stripe signature is checked with STRIPE_WEBHOOK_SECRET (fake calls fail).
  #   2. Each event is processed only once (replay protection).
  #   3. The amount Stripe actually charged must equal the booking's price,
  #      which the SERVER stored when the booking was made.
  class StripeController < ActionController::Base
    # Webhooks come from Stripe's servers, not from a browser form, so CSRF
    # tokens don't apply – the signature check replaces them.
    skip_forgery_protection

    def create
      event = Stripe::Webhook.construct_event(request.raw_post, request.headers["Stripe-Signature"].to_s, webhook_secret)

      ProcessedWebhookEvent.create!(provider: "stripe", event_id: event.id)
      handle(event)
      head :ok
    rescue JSON::ParserError, Stripe::SignatureVerificationError
      SecurityEvent.record(:webhook_signature_invalid, request: request)
      head :bad_request
    rescue ActiveRecord::RecordNotUnique
      head :ok # already processed – ignore the replay
    end

    private
      def webhook_secret
        ENV.fetch("STRIPE_WEBHOOK_SECRET") { Rails.env.production? ? raise("STRIPE_WEBHOOK_SECRET missing") : "whsec_dev_only" }
      end

      def handle(event)
        return unless event.type == "payment_intent.succeeded"

        intent  = event.data.object
        booking = Booking.find_by(id: intent.metadata["booking_id"])
        return unless booking

        if intent.amount_received.to_i == booking.price_cents && intent.currency.to_s.casecmp?(booking.currency)
          Rails.logger.info("[PAYMENT] booking=#{booking.id} paid #{booking.price_cents} #{booking.currency}")
          # V1.1: mark the deposit as paid here (payments table, US-31)
        else
          SecurityEvent.record(:booking_price_tampering, booking_id: booking.id,
                               expected: booking.price_cents, received: intent.amount_received, currency: intent.currency)
        end
      end
  end
end
