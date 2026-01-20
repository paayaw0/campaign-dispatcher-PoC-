# Campaign Dispatcher PoC

Hotwire-enabled Rails 8 proof of concept for drafting SMS/email campaigns, queueing recipients, and streaming live delivery progress via Sidekiq jobs.

## Prerequisites

- Ruby 3.2.x (RVM, rbenv, or asdf recommended)
- Bundler (`gem install bundler`)
- PostgreSQL running locally
- Redis server (for Sidekiq + optional Action Cable adapter)
- Google Chrome + Chromedriver (system specs)

## Setup

1. Install gems:
	```bash
	bundle install
	```
2. Prepare the database:
	```bash
	bin/rails db:create db:migrate
	```
3. (Optional) Load seeds or create campaigns via the UI.

## Running the stack

Open three terminals:

1. **Redis**
	```bash
	redis-server
	```
	or start the service via your package manager (e.g., `brew services start redis`).

2. **Sidekiq worker**
	```bash
	bundle exec sidekiq
	```
	Sidekiq reads Redis settings from `config/sidekiq.yml` if present; defaults to `redis://localhost:6379/0`.

3. **Rails server**
	```bash
	bin/dev
	```
	`bin/dev` runs the Hotwire-friendly dev server; `bin/rails server` works if you do not need the Procfile setup. Visit http://localhost:3000 to access the dashboard.

Sidekiq Web UI is mounted at `/sidekiq` when Rails is running, allowing job inspection.

## Running tests

```bash
bundle exec rspec
```

System specs launch headless Chrome through Selenium. Ensure Chrome/Chromedriver versions match; install via your package manager if needed.

## Troubleshooting

- If you see `uninitialized constant Sidekiq::Web`, ensure `require "sidekiq/web"` exists in `config/routes.rb`.
- For `Status code :unprocessable_entity is deprecated` warnings, update RSpec expectations to `:unprocessable_content` once Rack support lands.
- If Turbo streams do not appear in tests, confirm Redis is running and Action Cable (async adapter in test) is configured.

## Deployment notes

This PoC assumes single-host deployment with Redis available. For production, configure:

- `config/cable.yml` to use Redis channels.
- Environment variables for Redis URL, Sidekiq concurrency, and database credentials.
- Reverse proxy/web server (nginx, Apache) terminating SSL before Puma.

## Architecture overview

- **Hotwire-first UI**: Campaign dashboards live in Turbo frames with live updates pushed over Action Cable; cards/recipient lists auto-refresh via model broadcasts.
- **Model-owned broadcasting**: `Campaign`/`Recipient` callbacks issue Turbo stream updates so controllers stay skinny and each domain object drives its own UI refresh cycle.
- **Background jobs via Sidekiq**: Launching a campaign enqueues `DispatchCampaignJob`, which simulates sending recipients one-by-one and emits status changes back to the dashboard.
- **Strict input parsing**: Campaign text area accepts mixed email/phone lines; parsing/validation runs inside the model to surface per-line errors immediately.
- **Deterministic system specs**: Tests drain the ActiveJob queue until empty so Turbo broadcasts complete before Capybara assertions, ensuring reliable coverage of live updates.
- **Turbo > Stimulus for realtime**: Live status widgets rely entirely on Turbo streams instead of Stimulus controllers so the backend remains the single source of truth—Action Cable pushes replacements as soon as jobs finish, avoiding duplicated client-side state or polling code.

## Future Improvements
- auth-protected routes to Sidekiq Web. Also, auth implementation for users of system, maybe rate-limiting as well.
- DB indexes to enhance performance for searching or iterating
- record and retry for failed jobs
- use factorybot instead of active record to create test objects
- more tests to test more edge cases