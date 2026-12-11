RSpec.configure do |config|
  # FactoryBot methods (build, create, build_stubbed) are available directly in
  # every spec: create(:claim, ...).
  config.include FactoryBot::Syntax::Methods
end
