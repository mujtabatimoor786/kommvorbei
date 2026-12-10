ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    parallelize(workers: 1)

    PASSWORD = "correct horse battery".freeze

    setup { Rack::Attack.reset! }

    def create_owner(email: "anna@example.com", slug: "salon-anna")
      user = User.create!(email_address: email, password: PASSWORD, first_name: "Anna")
      business = Business.create!(owner: user, name: "Salon #{slug}", slug: slug, category: "hairdresser", min_notice_minutes: 0)
      staff = business.staff_members.create!(display_name: "Anna", role: :owner, user: user)
      (0..6).each { |d| staff.working_hours.create!(weekday: d, start_time: "09:00", end_time: "18:00") }
      service = business.services.create!(name: "Haarschnitt", duration_minutes: 30, price_cents: 2500, buffer_minutes: 0)
      staff.staff_services.create!(service: service)
      [ user, business, staff, service ]
    end

    def create_booking(business, staff, service, starts_at:, email: "kunde@example.com")
      customer = business.customers.find_or_create_by!(email: email) { |c| c.name = "Kunde" }
      business.bookings.create!(service: service, staff_member: staff, customer: customer, starts_at: starts_at, status: :confirmed)
    end
  end
end

module ActionDispatch
  class IntegrationTest
    UA = { "HTTP_USER_AGENT" => "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 Chrome/130.0 Safari/537.36" }.freeze

    %i[get post patch put delete].each do |verb|
      define_method(verb) do |path, **opts|
        opts[:headers] = UA.merge(opts[:headers] || {})
        super(path, **opts)
      end
    end

    def sign_in(user, password: ActiveSupport::TestCase::PASSWORD)
      post session_path, params: { email_address: user.email_address, password: password }
    end
  end
end
