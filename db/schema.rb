# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_10_153250) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "btree_gist"
  enable_extension "citext"
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "bookings", force: :cascade do |t|
    t.bigint "business_id", null: false
    t.bigint "service_id", null: false
    t.bigint "staff_member_id", null: false
    t.bigint "customer_id", null: false
    t.datetime "starts_at", null: false
    t.datetime "ends_at", null: false
    t.datetime "blocked_until", null: false
    t.integer "status", default: 1, null: false
    t.integer "source", default: 0, null: false
    t.integer "price_cents", default: 0, null: false
    t.string "currency", default: "EUR", null: false
    t.string "manage_token", null: false
    t.text "customer_note"
    t.datetime "cancelled_at"
    t.datetime "reminder_sent_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["business_id", "starts_at"], name: "index_bookings_on_business_id_and_starts_at"
    t.index ["business_id"], name: "index_bookings_on_business_id"
    t.index ["customer_id"], name: "index_bookings_on_customer_id"
    t.index ["manage_token"], name: "index_bookings_on_manage_token", unique: true
    t.index ["service_id"], name: "index_bookings_on_service_id"
    t.index ["staff_member_id"], name: "index_bookings_on_staff_member_id"
    t.index ["status", "starts_at"], name: "index_bookings_on_status_and_starts_at"
    t.check_constraint "price_cents >= 0", name: "bookings_price_non_negative"
    t.check_constraint "starts_at < ends_at AND ends_at <= blocked_until", name: "bookings_times_valid"
    t.exclusion_constraint "staff_member_id WITH =, tsrange(starts_at, blocked_until) WITH &&", where: "status = ANY (ARRAY[0, 1])", using: :gist, name: "bookings_no_overlap"
  end

  create_table "businesses", force: :cascade do |t|
    t.bigint "owner_id", null: false
    t.string "name", null: false
    t.citext "slug", null: false
    t.string "category", null: false
    t.text "description"
    t.string "phone"
    t.string "email"
    t.string "street"
    t.string "postal_code"
    t.string "city"
    t.string "time_zone", default: "Europe/Berlin", null: false
    t.integer "min_notice_minutes", default: 120, null: false
    t.integer "max_advance_days", default: 60, null: false
    t.integer "cancellation_deadline_hours", default: 24, null: false
    t.string "legal_name"
    t.string "legal_representative"
    t.string "register_entry"
    t.string "vat_id"
    t.integer "status", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["owner_id"], name: "index_businesses_on_owner_id"
    t.index ["slug"], name: "index_businesses_on_slug", unique: true
    t.check_constraint "slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'::citext", name: "businesses_slug_format"
  end

  create_table "consents", force: :cascade do |t|
    t.bigint "customer_id", null: false
    t.string "kind", null: false
    t.string "policy_version", null: false
    t.datetime "given_at", null: false
    t.datetime "withdrawn_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["customer_id"], name: "index_consents_on_customer_id"
  end

  create_table "customers", force: :cascade do |t|
    t.bigint "business_id", null: false
    t.bigint "user_id"
    t.string "name", null: false
    t.string "email"
    t.string "phone"
    t.text "notes"
    t.integer "no_show_count", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["business_id", "email"], name: "index_customers_on_business_id_and_email"
    t.index ["business_id"], name: "index_customers_on_business_id"
    t.index ["user_id"], name: "index_customers_on_user_id"
  end

  create_table "processed_webhook_events", force: :cascade do |t|
    t.string "provider", null: false
    t.string "event_id", null: false
    t.datetime "created_at", null: false
    t.index ["provider", "event_id"], name: "index_processed_webhook_events_on_provider_and_event_id", unique: true
  end

  create_table "security_events", force: :cascade do |t|
    t.string "event", null: false
    t.bigint "user_id"
    t.string "ip_address"
    t.string "path"
    t.string "user_agent"
    t.jsonb "details", default: {}, null: false
    t.datetime "created_at", null: false
    t.index ["event", "created_at"], name: "index_security_events_on_event_and_created_at"
    t.index ["ip_address", "created_at"], name: "index_security_events_on_ip_address_and_created_at"
    t.index ["user_id"], name: "index_security_events_on_user_id"
  end

  create_table "services", force: :cascade do |t|
    t.bigint "business_id", null: false
    t.string "name", null: false
    t.text "description"
    t.integer "duration_minutes", null: false
    t.integer "buffer_minutes", default: 0, null: false
    t.integer "price_cents", default: 0, null: false
    t.string "currency", default: "EUR", null: false
    t.boolean "active", default: true, null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["business_id"], name: "index_services_on_business_id"
    t.check_constraint "duration_minutes >= 5 AND duration_minutes <= 480 AND (duration_minutes % 5) = 0", name: "services_duration_valid"
    t.check_constraint "price_cents >= 0 AND buffer_minutes >= 0", name: "services_non_negative"
  end

  create_table "sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "staff_members", force: :cascade do |t|
    t.bigint "business_id", null: false
    t.bigint "user_id"
    t.string "display_name", null: false
    t.integer "role", default: 1, null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["business_id"], name: "index_staff_members_on_business_id"
    t.index ["user_id"], name: "index_staff_members_on_user_id"
  end

  create_table "staff_services", force: :cascade do |t|
    t.bigint "staff_member_id", null: false
    t.bigint "service_id", null: false
    t.index ["service_id"], name: "index_staff_services_on_service_id"
    t.index ["staff_member_id", "service_id"], name: "index_staff_services_on_staff_member_id_and_service_id", unique: true
    t.index ["staff_member_id"], name: "index_staff_services_on_staff_member_id"
  end

  create_table "time_offs", force: :cascade do |t|
    t.bigint "business_id", null: false
    t.bigint "staff_member_id"
    t.datetime "starts_at", null: false
    t.datetime "ends_at", null: false
    t.string "reason"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["business_id"], name: "index_time_offs_on_business_id"
    t.index ["staff_member_id"], name: "index_time_offs_on_staff_member_id"
    t.check_constraint "starts_at < ends_at", name: "time_offs_order_valid"
  end

  create_table "users", force: :cascade do |t|
    t.citext "email_address", null: false
    t.string "password_digest", null: false
    t.string "first_name"
    t.string "last_name"
    t.string "locale", default: "de", null: false
    t.boolean "platform_admin", default: false, null: false
    t.datetime "deleted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
  end

  create_table "working_hours", force: :cascade do |t|
    t.bigint "staff_member_id", null: false
    t.integer "weekday", null: false
    t.time "start_time", null: false
    t.time "end_time", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["staff_member_id"], name: "index_working_hours_on_staff_member_id"
    t.check_constraint "start_time < end_time", name: "working_hours_order_valid"
    t.check_constraint "weekday >= 0 AND weekday <= 6", name: "working_hours_weekday_valid"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "bookings", "businesses"
  add_foreign_key "bookings", "customers"
  add_foreign_key "bookings", "services"
  add_foreign_key "bookings", "staff_members"
  add_foreign_key "businesses", "users", column: "owner_id"
  add_foreign_key "consents", "customers"
  add_foreign_key "customers", "businesses"
  add_foreign_key "customers", "users"
  add_foreign_key "security_events", "users", on_delete: :nullify
  add_foreign_key "services", "businesses"
  add_foreign_key "sessions", "users"
  add_foreign_key "staff_members", "businesses"
  add_foreign_key "staff_members", "users"
  add_foreign_key "staff_services", "services"
  add_foreign_key "staff_services", "staff_members"
  add_foreign_key "time_offs", "businesses"
  add_foreign_key "time_offs", "staff_members"
  add_foreign_key "working_hours", "staff_members"
end
