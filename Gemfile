source "https://rubygems.org"

# Ruby 3.3 series. Render and GitHub Actions use the patched 3.3.14 release;
# the flexible requirement also allows the local 3.3.8 toolchain.
ruby "~> 3.3.0"

# --- Framework --------------------------------------------------------------
# Rails 7.1.6 (pinned to the runtime version documented in README.md).
gem "rails", "~> 7.1.6"

# Asset pipeline, JavaScript and Hotwire defaults.
gem "sprockets-rails"
gem "importmap-rails"
gem "turbo-rails"
gem "stimulus-rails"

# Web server and database.
gem "puma", ">= 5.0"
gem "sqlite3", ">= 1.4"

# Password hashing for has_secure_password.
gem "bcrypt", "~> 3.1.7"

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem.
gem "tzinfo-data", platforms: %i[ windows jruby ]

# Reduces boot times through caching; required in config/boot.rb.
gem "bootsnap", require: false

group :development, :test do
  # Debugging helpers (only active when explicitly required).
  gem "debug", platforms: %i[ mri windows ]

  # Load environment variables from .env in development and test.
  gem "dotenv-rails"

  # Unit / integration testing.
  gem "rspec-rails", "~> 7.1"
  gem "factory_bot_rails", "~> 6.4"

  # Acceptance testing (BDD).
  gem "cucumber-rails", "~> 3.1", require: false
  gem "capybara", "~> 3.40"
  gem "database_cleaner-active_record", "~> 2.2"
end

group :test do
  # Code coverage. Started from spec/rails_helper.rb.
  gem "simplecov", "~> 0.22", require: false

  # Assertions for regular expressions on rendered pages (Cucumber/RSpec).
  gem "rails-controller-testing"
end

group :development do
  # Use console on exceptions pages.
  gem "web-console"
end
