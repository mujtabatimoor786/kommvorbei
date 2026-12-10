require "test_helper"

# One test (or more) per item of the security checklist.
class SecurityTest < ActionDispatch::IntegrationTest
  setup do
    @user, @business, @staff, @service = create_owner
    @tomorrow_10 = Time.zone.parse("#{Date.current + 1} 10:00")
  end

  # 1 – authentication
  test "#1 dashboard requires login" do
    get dashboard_root_path
    assert_redirected_to new_session_path
  end

  test "#1 owners can only see their OWN bookings (no IDOR)" do
    other_user, other_business, other_staff, other_service = create_owner(email: "bob@example.com", slug: "bobs-bikes")
    foreign = create_booking(other_business, other_staff, other_service, starts_at: @tomorrow_10)

    sign_in @user
    patch dashboard_booking_path(foreign), params: { booking: { status: "cancelled" } }
    assert_response :not_found
    assert foreign.reload.confirmed?
  end

  test "#1 login works and failed logins don't reveal whether the email exists" do
    sign_in @user, password: "wrong password!!"
    wrong_password_flash = flash[:alert]
    post session_path, params: { email_address: "nobody@example.com", password: "whatever12345" }
    assert_equal wrong_password_flash, flash[:alert]

    sign_in @user
    assert_redirected_to dashboard_root_url
  end

  # 5 – password hashing
  test "#5 passwords are stored as bcrypt hashes only" do
    assert @user.password_digest.start_with?("$2a$")
    refute_includes User.connection.select_value("SELECT password_digest FROM users WHERE id = #{@user.id.to_i}"), PASSWORD
    refute User.column_names.include?("password")
  end

  # 6 – server-side validation
  test "#6 booking form is validated on the server" do
    post public_bookings_path(@business.slug, service_id: @service.id),
         params: { booking_form: { starts_at: @tomorrow_10.iso8601, name: "", email: "not-an-email", privacy_consent: "0" } }
    assert_response :unprocessable_content
    assert_equal 0, Booking.count
  end

  test "#6 users cannot make themselves admin through the sign-up form" do
    post signup_path, params: {
      accept_terms: "1",
      user: { email_address: "evil@example.com", password: PASSWORD, password_confirmation: PASSWORD, platform_admin: true },
      business: { name: "Evil", slug: "evil-shop", category: "other" }
    }
    refute User.find_by(email_address: "evil@example.com").platform_admin?
  end

  # 7 – XSS
  test "#7 user input is HTML-escaped and a strict CSP is sent" do
    @business.update!(description: %(<script>alert("xss")</script>))
    get public_business_path(@business.slug)
    refute_includes response.body, %(<script>alert("xss")</script>)
    assert_includes response.body, "&lt;script&gt;"
    csp = response.headers["Content-Security-Policy"]
    assert_match "script-src 'self' 'nonce-", csp
    refute_match "unsafe-inline", csp
  end

  # 8 – logging & monitoring
  test "#8 failed logins are recorded as security events" do
    assert_difference -> { SecurityEvent.where(event: "login_failed").count }, 1 do
      sign_in @user, password: "definitely wrong"
    end
  end

  # 9 – admin lockdown
  test "#9 admin area is a 404 for visitors and normal owners, and is logged" do
    get "/admin"
    assert_response :not_found

    sign_in @user
    assert_difference -> { SecurityEvent.where(event: "admin_access_denied").count }, 1 do
      get "/admin"
    end
    assert_response :not_found
  end

  test "#9 platform admins can open the admin area" do
    @user.update!(platform_admin: true)
    sign_in @user
    get "/admin"
    assert_response :success
  end

  # 10 – parameterized queries
  test "#10 SQL injection in the slug just finds nothing" do
    get "/salon-anna'%20OR%201=1--"
    assert_response :not_found
    get api_v1_business_path("x' OR '1'='1")
    assert_response :not_found
  end

  # 12 – rate limiting
  test "#12 too many login attempts are throttled" do
    statuses = 12.times.map do
      post session_path, params: { email_address: "x#{rand(9999)}@example.com", password: "wrong-password!" }
      response.status
    end
    assert_includes statuses, 429
    assert SecurityEvent.where(event: "rate_limited").exists?
  end

  # 13 – CORS
  test "#13 CORS: foreign websites get no access headers" do
    get api_v1_business_path(@business.slug), headers: { "Origin" => "https://evil.example" }
    assert_nil response.headers["Access-Control-Allow-Origin"]
    get public_business_path(@business.slug), headers: { "Origin" => "http://localhost:3000" }
    assert_nil response.headers["Access-Control-Allow-Origin"], "HTML pages are never shared cross-origin"
  end

  # 14 – security headers
  test "#14 security headers are present" do
    get root_path
    assert_equal "DENY", response.headers["X-Frame-Options"]
    assert_equal "nosniff", response.headers["X-Content-Type-Options"]
    assert_equal "strict-origin-when-cross-origin", response.headers["Referrer-Policy"]
    assert_match "camera=()", response.headers["Permissions-Policy"]
    assert_match "frame-ancestors 'none'", response.headers["Content-Security-Policy"]
  end

  # 15 – session cookies
  test "#15 session cookie is HttpOnly and SameSite=Lax, and old sessions expire" do
    sign_in @user
    cookie = Array(response.headers["Set-Cookie"]).join("\n").lines.find { |l| l.start_with?("session_id=") }
    assert_match(/httponly/i, cookie)
    assert_match(/samesite=lax/i, cookie)

    Session.last.update_column(:created_at, 15.days.ago)
    get dashboard_root_path
    assert_redirected_to new_session_path
  end

  # 16 – CSRF
  test "#16 forms without a CSRF token are rejected" do
    ActionController::Base.allow_forgery_protection = true
    post public_bookings_path(@business.slug, service_id: @service.id), params: { booking_form: { name: "x" } }
    assert_response :unprocessable_content
    assert SecurityEvent.where(event: "invalid_csrf_token").exists?
  ensure
    ActionController::Base.allow_forgery_protection = false
  end

  # 17 – password reset links expire
  test "#17 password reset links expire after 15 minutes and work only once" do
    token = @user.password_reset_token

    travel 16.minutes do
      get edit_password_path(token)
      assert_redirected_to new_password_path
    end

    put password_path(token), params: { password: "brand new password 1", password_confirmation: "brand new password 1" }
    assert_redirected_to new_session_path
    get edit_password_path(token) # same link again
    assert_redirected_to new_password_path
  end

  # 18 – upload restrictions
  test "#18 only small PNG/JPEG/WebP logos are accepted" do
    sign_in @user
    svg = Rack::Test::UploadedFile.new(StringIO.new(%(<svg xmlns="http://www.w3.org/2000/svg"><script>alert(1)</script></svg>)), "image/png", original_filename: "logo.png")
    patch dashboard_business_path, params: { business: { logo: svg } }
    assert_response :unprocessable_content
    refute @business.reload.logo.attached?
    assert SecurityEvent.where(event: "upload_rejected").exists?
  end

  # 19 – prices & payments
  test "#19 the price always comes from the server, never from the form" do
    post public_bookings_path(@business.slug, service_id: @service.id), params: {
      booking_form: { starts_at: @tomorrow_10.iso8601, name: "Lena", email: "lena@example.com", privacy_consent: "1", price_cents: "1" }
    }
    assert_equal 2500, Booking.last.price_cents
    assert SecurityEvent.where(event: "booking_price_tampering").exists?
  end

  test "#19 Stripe webhooks with a wrong signature are rejected" do
    post "/webhooks/stripe", params: { type: "payment_intent.succeeded" }.to_json,
         headers: { "Stripe-Signature" => "t=1,v1=forged", "CONTENT_TYPE" => "application/json" }
    assert_response :bad_request
    assert SecurityEvent.where(event: "webhook_signature_invalid").exists?
  end

  test "#19 a correctly signed webhook with the wrong amount is flagged" do
    booking = create_booking(@business, @staff, @service, starts_at: @tomorrow_10)
    payload = { id: "evt_1", object: "event", type: "payment_intent.succeeded",
                data: { object: { id: "pi_1", object: "payment_intent", amount_received: 100, currency: "eur", metadata: { booking_id: booking.id.to_s } } } }.to_json
    timestamp = Time.now.to_i
    signature = Stripe::Webhook::Signature.compute_signature(Time.at(timestamp), payload, "whsec_dev_only")
    post "/webhooks/stripe", params: payload, headers: { "Stripe-Signature" => "t=#{timestamp},v1=#{signature}", "CONTENT_TYPE" => "application/json" }
    assert_response :ok
    assert SecurityEvent.where(event: "booking_price_tampering").exists?

    post "/webhooks/stripe", params: payload, headers: { "Stripe-Signature" => "t=#{timestamp},v1=#{signature}", "CONTENT_TYPE" => "application/json" }
    assert_equal 1, ProcessedWebhookEvent.count, "replayed events are processed once"
  end

  # 3 – database security
  test "#3 customer phone and notes are encrypted at rest" do
    customer = @business.customers.create!(name: "Lena", email: "lena@example.com", phone: "0170 1234567", notes: "Allergie gegen Haarspray")
    raw = Customer.connection.select_one("SELECT phone, notes, email FROM customers WHERE id = #{customer.id.to_i}")
    refute_includes raw["phone"], "0170"
    refute_includes raw["notes"], "Allergie"
    refute_includes raw["email"], "lena@"
    assert_equal customer, @business.customers.find_by(email: "LENA@example.com")
  end
end
