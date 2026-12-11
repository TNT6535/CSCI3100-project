require "spec_helper"

# Coverage must be started before the Rails environment is loaded.
require_relative "support/coverage"

ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"

# Prevent database truncation if the environment is production.
abort("The Rails environment is running in production mode!") if Rails.env.production?

require "rspec/rails"

# Load every support file (helpers, matchers, FactoryBot configuration).
Rails.root.glob("spec/support/**/*.rb").sort_by(&:to_s).each { |file| require file }

# Checks for pending migrations and applies them before tests are run.
begin
  ActiveRecord::Migration.maintain_test_schema!
rescue ActiveRecord::PendingMigrationError => e
  abort e.to_s.strip
end

RSpec.configure do |config|
  # Each example runs inside a transaction that is rolled back afterwards.
  config.use_transactional_fixtures = true

  # Infer spec type (model, request, ...) from the directory name.
  config.infer_spec_type_from_file_location!

  # Filter lines from Rails gems in backtraces.
  config.filter_rails_from_backtrace!

  # Disable the should-syntax; the project uses expect syntax only.
  config.expect_with :rspec do |expectations|
    expectations.syntax = :expect
  end
end
