# Kommvorbei

Online booking for local service businesses (hairdressers, physios, driving schools …).
Rails 8.1 · PostgreSQL 16 · Hotwire (Turbo) · glass design.

## Run it locally

```bash
# 1. Ruby 3.3.14 or newer (older 3.3.x versions have a critical security hole)
rbenv install 3.3.14            # or: asdf install ruby 3.3.14

# 2. PostgreSQL user for the app (once)
createuser -d -P kommvorbei     # choose a password

# 3. Install & set up
bundle install
export DB_PASSWORD=<the password from step 2>
bin/rails db:setup              # creates DBs, loads schema + demo data (prints demo logins)
bin/dev                         # http://localhost:3000
```

Demo pages after seeding:
- Landing page: http://localhost:3000
- Public booking page: http://localhost:3000/salon-anna
- Owner dashboard: log in with the printed owner account
- Admin area: http://localhost:3000/admin (only works when logged in as the printed admin)

## Checks

```bash
bin/rails test          # 26 tests, incl. one per security item
bin/security-check      # Brakeman, bundler-audit, importmap audit, exposed files, gitleaks …
bin/rubocop             # code style
```

CI (`.github/workflows/ci.yml`) runs all three on every push.

## Security checklist – where each item lives

| # | Item | Where |
|---|------|-------|
| 1 | Proper authentication | Rails 8 auth (`app/controllers/concerns/authentication.rb`): server-side sessions, 14-day max age, session-id reset on login. Authorization: `Dashboard::BaseController` scopes every query to the owner's own business (no IDOR). |
| 2 | Hide API keys | All secrets via environment variables (`.env.example`), never in git. Logs filter secrets & personal data (`filter_parameter_logging.rb`). Local encryption keys derived from the machine's own secret, not hard-coded. |
| 3 | Secure the database | Constraints in the DB (CHECK, UNIQUE, FK, exclusion constraint against double bookings), `sslmode=require` in production, 5 s statement timeout, customer email/phone/notes encrypted at rest (Active Record Encryption). |
| 4 | Enforce HTTPS | `force_ssl` + HSTS (1 year, preload) in `config/environments/production.rb`. |
| 5 | Hash passwords | bcrypt via `has_secure_password`; 12–72 characters. |
| 6 | Server-side validation | Model validations + `BookingForm`; strong parameters (e.g. `platform_admin` can't be set from a form). |
| 7 | XSS protection | ERB auto-escaping, strict Content-Security-Policy with nonces (no `unsafe-inline`), CSP violation reports logged. |
| 8 | Log & monitor | `SecurityEvent.record` → `security_events` table + `[SECURITY]` log lines (failed logins, rate limits, admin probes, CSRF failures, tampering, bad uploads, bad webhooks). Brute-force alert after 20 failed logins/10 min. Admin page shows recent events. |
| 9 | Lock down admin routes | Two layers: routing constraint (non-admins get 404) + `Admin::BaseController` check. Every attempt is logged. |
| 10 | Parameterized queries | Only Active Record query methods / bound parameters; Brakeman checks for SQL injection. |
| 11 | Check environment | `config/initializers/00_environment_check.rb` refuses to boot production with missing/weak settings; `bin/security-check --prod-env`. |
| 12 | Rate limiting | Rack::Attack (login per IP + per email, sign-up, password reset, bookings, global) + Rails `rate_limit` in controllers. |
| 13 | Restrict CORS | Only `/api/*`, only origins in `ALLOWED_ORIGINS`, no credentials. |
| 14 | Security headers | CSP, HSTS, X-Frame-Options DENY, nosniff, Referrer-Policy, Permissions-Policy, COOP/CORP (`config/application.rb`). |
| 15 | Secure session cookies | HttpOnly, Secure (production), SameSite=Lax, signed; sessions expire after 14 days. |
| 16 | CSRF protection | `protect_from_forgery with: :exception`; failures logged. Webhooks use signature verification instead. |
| 17 | Expiring reset links | Signed tokens valid 15 minutes, single use (tied to the password hash); all sessions logged out after reset. |
| 18 | Upload restrictions | Logo: PNG/JPEG/WebP only (type sniffed from file content), max 2 MB; only images served inline. |
| 19 | Verify prices & payments | Booking price copied from the service on the server (form values ignored + logged). Stripe webhooks: signature check, replay protection, amount must match the stored price. |
| 20 | No production debug mode | `consider_all_requests_local = false`, web-console dev-only, log level info; checked by `bin/security-check`. |
| 21 | Update vulnerable dependencies | `bundler-audit` + `importmap audit` (in `bin/security-check` and CI). Ruby pinned to a patched version. |
| 22 | Remove unused packages | Removed: jbuilder, Action Text, Action Mailbox, Kamal, Thruster, Stimulus, image_processing, Capybara/Selenium, PWA files. |
| 23 | Exposed files | `bin/security-check` fails if `.env`, keys, dumps etc. are tracked or anything unexpected is in `public/`; `.gitignore` hardened. |
| 24 | Secrets in git history | `gitleaks git` scans every commit (`bin/security-check`, CI). |

## Before going live

- Set every variable from `.env.example` on the server; run `bin/security-check --prod-env` there.
- Use a database user that can only access the Kommvorbei databases (not a superuser).
- Connect a log service and alert on lines tagged `[SECURITY] [ALERT]`.
- Get a lawyer to check Impressum, Datenschutzerklärung and AGB texts.
