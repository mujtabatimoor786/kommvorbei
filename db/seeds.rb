# Demo data for development. Passwords are generated randomly unless overridden
# via environment variables.
abort "Seeds are for development only" if Rails.env.production?

def random_password = SecureRandom.base58(16)

admin_email = ENV["SEED_ADMIN_EMAIL"].presence || abort("Set SEED_ADMIN_EMAIL in .env before seeding")
admin_pw = ENV["SEED_ADMIN_PASSWORD"].presence || abort("Set SEED_ADMIN_PASSWORD in .env before seeding")
owner_pw = ENV.fetch("SEED_OWNER_PASSWORD") { random_password }

admin = User.find_or_initialize_by(email_address: admin_email)
admin.update!(
  password: admin_pw,
  first_name: ENV.fetch("SEED_ADMIN_FIRST_NAME", "Admin"),
  last_name: ENV.fetch("SEED_ADMIN_LAST_NAME", "User"),
  platform_admin: true
)

owner = User.find_or_initialize_by(email_address: "anna@salon-anna.test")
owner.update!(
  password: owner_pw,
  first_name: "Anna",
  last_name: "Berger"
)

business = Business.find_or_create_by!(slug: "salon-anna") do |b|
  b.owner = owner
  b.name = "Salon Anna"
  b.category = "hairdresser"
  b.city = "Weilheim"
  b.street = "Musterstraße 4"
  b.description = "Kleiner Salon mit großem Herz. Schnitt, Farbe, Beratung."
  b.min_notice_minutes = 60
end

staff = business.staff_members.find_or_create_by!(display_name: "Anna", role: :owner, user: owner)
(1..6).each do |day|
  staff.working_hours.find_or_create_by!(weekday: day, start_time: "09:00", end_time: "12:30")
  staff.working_hours.find_or_create_by!(weekday: day, start_time: "13:30", end_time: (day == 6 ? "15:00" : "18:00"))
end

[
  [ "Damenhaarschnitt & Föhnen", 45, 4800 ],
  [ "Herrenhaarschnitt", 30, 2500 ],
  [ "Färben & Schneiden", 120, 9500 ],
  [ "Kinderhaarschnitt", 20, 1500 ]
].each_with_index do |(name, minutes, cents), i|
  service = business.services.find_or_create_by!(name: name) do |s|
    s.duration_minutes = minutes
    s.price_cents = cents
    s.buffer_minutes = 10
    s.position = i
  end
  staff.staff_services.find_or_create_by!(service: service)
end

tomorrow = Date.current + 1
tomorrow += 1 if tomorrow.sunday?
[
  [ "Lena Huber", "lena@example.com", 0, "09:30" ],
  [ "Thomas Brandl", "thomas@example.com", 1, "10:30" ],
  [ "Sophie Wagner", "sophie@example.com", 2, "13:30" ]
].each do |name, email, idx, time|
  customer = business.customers.find_or_create_by!(email: email) { |c| c.name = name }
  starts_at = Time.zone.parse("#{tomorrow} #{time}")
  next if business.bookings.exists?(starts_at: starts_at)
  business.bookings.create!(
    service: business.services[idx],
    staff_member: staff,
    customer: customer,
    starts_at: starts_at,
    status: :confirmed
  )
end

puts <<~INFO
  Seeded. Log in at http://localhost:3000/session/new
    Owner: anna@salon-anna.test / #{owner_pw}
    Admin: #{admin.email_address} / #{admin_pw}
  Public booking page: http://localhost:3000/salon-anna
INFO
