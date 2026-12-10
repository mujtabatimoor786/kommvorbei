require_relative "../lib/constraints/admin_constraint"

Rails.application.routes.draw do
  root "pages#home"

  # Authentication (#1)
  resource  :session, only: %i[new create destroy]
  resources :passwords, param: :token, only: %i[new create edit update]
  get  "signup", to: "registrations#new", as: :signup
  post "signup", to: "registrations#create"

  # Owner dashboard (login required, scoped to own business)
  namespace :dashboard do
    root "calendar#show"
    resources :bookings, only: %i[new create update]
    resources :services, only: %i[index new create edit update]
    resource  :business, only: %i[edit update]
  end

  # #9 Admin: invisible (404) unless you're a logged-in platform admin
  namespace :admin, constraints: Constraints::AdminConstraint.new do
    root "businesses#index"
    resources :businesses, only: %i[index update]
  end

  # JSON for the future mobile app (#13 CORS applies here only)
  namespace :api do
    namespace :v1 do
      resources :businesses, only: :show, param: :slug
    end
  end

  post "webhooks/stripe", to: "webhooks/stripe#create"           # #19
  post "csp-violation-report", to: "csp_reports#create"         # #7 / #8
  get  "up" => "rails/health#show", as: :rails_health_check

  # Customer's secret link (view / cancel)
  get    "b/:token", to: "manage_bookings#show", as: :manage_booking
  delete "b/:token", to: "manage_bookings#destroy"

  # Public booking pages: kommvorbei.de/salon-anna (must stay last)
  scope ":slug", constraints: { slug: /[a-z0-9]+(?:-[a-z0-9]+)*/ } do
    get  "/",                to: "public/businesses#show", as: :public_business
    get  "book/:service_id", to: "public/bookings#new",    as: :new_public_booking
    post "bookings",         to: "public/bookings#create", as: :public_bookings
  end
end
