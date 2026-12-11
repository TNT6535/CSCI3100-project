# Code coverage is collected with SimpleCov. Run with:
#   COVERAGE=true bundle exec rspec
# The HTML report is written to coverage/index.html.
if ENV["COVERAGE"] || ENV["CI"]
  require "simplecov"

  SimpleCov.start "rails" do
    enable_coverage :branch

    # The project target is at least 80% of application code.
    minimum_coverage line: 80, branch: 80

    add_filter "/spec/"
    add_filter "/features/"
    add_filter "/config/"
    add_filter "/db/"

    add_group "Models", "app/models"
    add_group "Controllers", "app/controllers"
    add_group "Services", "app/services"
    add_group "Helpers", "app/helpers"
  end
end
