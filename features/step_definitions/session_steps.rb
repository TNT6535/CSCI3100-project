# Sign-in, sign-out and navigation steps.

Given("I am not signed in") do
  # Every scenario starts with a fresh cookie jar, so there is nothing to clear.
end

Given("I am signed in as {string}") do |email|
  step %(I sign in as "#{email}" with password "#{AcceptanceHelpers::DEFAULT_PASSWORD}")
  expect(page).to have_content("Signed in as")
  @current_user = User.find_by!(email: email)
end

When("I sign in as {string} with password {string}") do |email, password|
  visit login_path
  fill_in "Email", with: email
  fill_in "Password", with: password
  click_button "Sign in"

  @current_user = User.find_by(email: email) if page.has_content?("Signed in as")
end

When("I sign in as {string}") do |email|
  step %(I sign in as "#{email}" with password "#{AcceptanceHelpers::DEFAULT_PASSWORD}")
  @current_user = User.find_by!(email: email)
end

When("I sign out") do
  click_button "Sign out"
  @current_user = nil
end

When("I visit the claims page for {string}") do |society|
  visit society_claims_path(society_named(society))
end

When("I visit the budget page for {string}") do |society|
  visit society_budget_path(society_named(society))
end

When("I visit the claim page for {string}") do |title|
  claim = latest_claim(title)
  visit society_claim_path(claim.society, claim)
end
