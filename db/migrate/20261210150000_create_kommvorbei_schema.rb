# Kommvorbei – initial schema (MVP).
# Security notes:
#  - #3  Integrity rules live IN the database (NOT NULL, CHECK, UNIQUE, FKs,
#        exclusion constraint), so a bug in Ruby code can't write bad data.
#  - #5  Only password_digest (bcrypt) is stored, never the password.
#  - #15 Sessions are server-side rows; the cookie only holds a signed id.
class CreateKommvorbeiSchema < ActiveRecord::Migration[8.1]
  def change
    enable_extension "btree_gist"
    enable_extension "citext"

    create_table :users do |t|
      t.citext   :email_address,   null: false
      t.string   :password_digest, null: false
      t.string   :first_name
      t.string   :last_name
      t.string   :locale,          null: false, default: "de"
      t.boolean  :platform_admin,  null: false, default: false
      t.datetime :deleted_at
      t.timestamps
    end
    add_index :users, :email_address, unique: true

    create_table :sessions do |t|
      t.references :user, null: false, foreign_key: true
      t.string :ip_address
      t.string :user_agent
      t.timestamps
    end

    create_table :businesses do |t|
      t.references :owner, null: false, foreign_key: { to_table: :users }
      t.string  :name,     null: false
      t.citext  :slug,     null: false
      t.string  :category, null: false
      t.text    :description
      t.string  :phone
      t.string  :email
      t.string  :street
      t.string  :postal_code
      t.string  :city
      t.string  :time_zone, null: false, default: "Europe/Berlin"
      t.integer :min_notice_minutes,          null: false, default: 120
      t.integer :max_advance_days,            null: false, default: 60
      t.integer :cancellation_deadline_hours, null: false, default: 24
      t.string  :legal_name
      t.string  :legal_representative
      t.string  :register_entry
      t.string  :vat_id
      t.integer :status, null: false, default: 0
      t.timestamps
    end
    add_index :businesses, :slug, unique: true
    add_check_constraint :businesses, "slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'", name: "businesses_slug_format"

    create_table :staff_members do |t|
      t.references :business, null: false, foreign_key: true
      t.references :user,     foreign_key: true
      t.string  :display_name, null: false
      t.integer :role,   null: false, default: 1
      t.boolean :active, null: false, default: true
      t.timestamps
    end

    create_table :services do |t|
      t.references :business, null: false, foreign_key: true
      t.string  :name,             null: false
      t.text    :description
      t.integer :duration_minutes, null: false
      t.integer :buffer_minutes,   null: false, default: 0
      t.integer :price_cents,      null: false, default: 0
      t.string  :currency,         null: false, default: "EUR"
      t.boolean :active,           null: false, default: true
      t.integer :position,         null: false, default: 0
      t.timestamps
    end
    add_check_constraint :services, "duration_minutes BETWEEN 5 AND 480 AND duration_minutes % 5 = 0", name: "services_duration_valid"
    add_check_constraint :services, "price_cents >= 0 AND buffer_minutes >= 0", name: "services_non_negative"

    create_table :staff_services do |t|
      t.references :staff_member, null: false, foreign_key: true
      t.references :service,      null: false, foreign_key: true
    end
    add_index :staff_services, [ :staff_member_id, :service_id ], unique: true

    create_table :working_hours do |t|
      t.references :staff_member, null: false, foreign_key: true
      t.integer :weekday,    null: false
      t.time    :start_time, null: false
      t.time    :end_time,   null: false
      t.timestamps
    end
    add_check_constraint :working_hours, "weekday BETWEEN 0 AND 6", name: "working_hours_weekday_valid"
    add_check_constraint :working_hours, "start_time < end_time",   name: "working_hours_order_valid"

    create_table :time_offs do |t|
      t.references :business,     null: false, foreign_key: true
      t.references :staff_member, foreign_key: true
      t.datetime :starts_at, null: false
      t.datetime :ends_at,   null: false
      t.string   :reason
      t.timestamps
    end
    add_check_constraint :time_offs, "starts_at < ends_at", name: "time_offs_order_valid"

    create_table :customers do |t|
      t.references :business, null: false, foreign_key: true
      t.references :user,     foreign_key: true
      t.string  :name,  null: false
      t.string  :email                 # encrypted (deterministic) – see Customer model
      t.string  :phone                 # encrypted
      t.text    :notes                 # encrypted, business-only
      t.integer :no_show_count, null: false, default: 0
      t.timestamps
    end
    add_index :customers, [ :business_id, :email ]

    create_table :bookings do |t|
      t.references :business,     null: false, foreign_key: true
      t.references :service,      null: false, foreign_key: true
      t.references :staff_member, null: false, foreign_key: true
      t.references :customer,     null: false, foreign_key: true
      t.datetime :starts_at,     null: false
      t.datetime :ends_at,       null: false
      t.datetime :blocked_until, null: false
      t.integer  :status, null: false, default: 1
      t.integer  :source, null: false, default: 0
      t.integer  :price_cents, null: false, default: 0
      t.string   :currency,    null: false, default: "EUR"
      t.string   :manage_token, null: false
      t.text     :customer_note
      t.datetime :cancelled_at
      t.datetime :reminder_sent_at
      t.timestamps
    end
    add_index :bookings, :manage_token, unique: true
    add_index :bookings, [ :business_id, :starts_at ]
    add_index :bookings, [ :status, :starts_at ]
    add_check_constraint :bookings, "starts_at < ends_at AND ends_at <= blocked_until", name: "bookings_times_valid"
    add_check_constraint :bookings, "price_cents >= 0", name: "bookings_price_non_negative"
    add_exclusion_constraint :bookings,
      "staff_member_id WITH =, tsrange(starts_at, blocked_until) WITH &&",
      using: :gist, where: "status IN (0, 1)", name: "bookings_no_overlap"

    create_table :consents do |t|
      t.references :customer, null: false, foreign_key: true
      t.string   :kind,           null: false
      t.string   :policy_version, null: false
      t.datetime :given_at,       null: false
      t.datetime :withdrawn_at
      t.timestamps
    end

    # #8 Audit trail of suspicious / security-relevant activity
    create_table :security_events do |t|
      t.string     :event,      null: false
      t.references :user,       foreign_key: { on_delete: :nullify }
      t.string     :ip_address
      t.string     :path
      t.string     :user_agent
      t.jsonb      :details,    null: false, default: {}
      t.datetime   :created_at, null: false
    end
    add_index :security_events, [ :event, :created_at ]
    add_index :security_events, [ :ip_address, :created_at ]

    create_table :processed_webhook_events do |t|   # #19 replay protection for Stripe webhooks
      t.string :provider,  null: false
      t.string :event_id,  null: false
      t.datetime :created_at, null: false
    end
    add_index :processed_webhook_events, [ :provider, :event_id ], unique: true
  end
end
