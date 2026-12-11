# Steps for the platform-administration area.
Given("a platform administrator named {string} with email {string}") do |name, email|
  create_person(name: name, email: email, platform_admin: true)
end

When("I visit the admin dashboard") do
  visit admin_root_path
end

When("I create a society named {string} with a budget of {string}") do |name, budget|
  within("section", text: "Create a society") do
    fill_in "Name", with: name
    fill_in "Budget", with: budget
    click_button "Create society"
  end
end

Then("the society {string} should have a budget of {string}") do |name, amount|
  expect(society_named(name).budget_cents).to eq(Money.to_cents(amount))
end

When("I add the user {string} to {string} as a {string}") do |email, society, role|
  within("section", text: "Add a user to a society") do
    fill_in "Email", with: email
    select society, from: "Society"
    select role.humanize, from: "Role"
    click_button "Add to society"
  end
end

When("I edit the budget of {string} to {string}") do |name, amount|
  within("section", text: "Societies") do
    within("tr", text: name) { click_link "Edit" }
  end

  fill_in "Budget", with: amount
  click_button "Update society"
end

When("I visit the new user page") do
  visit new_admin_user_path
end

When("I create a user named {string} with email {string}") do |name, email|
  fill_in "Name", with: name
  fill_in "Email", with: email
  fill_in "Password", with: AcceptanceHelpers::DEFAULT_PASSWORD
  fill_in "Password confirmation", with: AcceptanceHelpers::DEFAULT_PASSWORD
  click_button "Create user"
end

Then("a user {string} should exist") do |email|
  expect(User.exists?(email: email.downcase)).to be(true)
end

When("I remove {string} from {string}") do |email, society|
  within("tr", text: email) do
    click_button "Remove from #{society}"
  end
end
