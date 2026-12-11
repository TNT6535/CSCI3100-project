# Full local build: unit/request specs (with coverage) then acceptance tests.
#
#   bundle exec rails ci
#
# The same two commands run in GitHub Actions (.github/workflows/ci.yml).
desc "Run the complete test suite: RSpec then Cucumber"
task ci: :environment do
  sh({ "COVERAGE" => "true" }, "bundle exec rspec")
  sh "bundle exec cucumber --publish-quiet"
end

# `bin/ci` is the shebang-friendly entry point used in documentation.
desc "Alias for ci"
task :test_all => :ci
