# Steps for the officer-only member roster.
When("I visit the members page for {string}") do |society|
  visit society_members_path(society_named(society))
end

When("I add the user {string} as a {string}") do |email, role|
  within("section", text: "Add a member") do
    fill_in "Email", with: email
    select role.humanize, from: "Role"
    click_button "Add member"
  end
end

When("I change {string} to {string}") do |email, role|
  within("tr", text: email) do
    find("select[name='membership[role]']").select(role.humanize)
    click_button "Update role"
  end
end

# The UI does not offer a role control on your own row, so this proves the
# server also refuses the request when it is crafted directly.
When("I try to change my own role to {string}") do |role|
  membership = membership_for(@current_user.email, current_society.name)
  page.driver.submit(
    :patch,
    society_member_path(current_society, membership),
    { "membership" => { "role" => role } }
  )
end

When("I remove {string}") do |email|
  within("tr", text: email) do
    click_button "Remove"
  end
end

Then("{string} should be a {string} of {string}") do |email, role, society|
  membership = membership_for(email, society)

  expect(membership).not_to be_nil
  expect(membership.role).to eq(role)
end

Then("{string} should be an {string} of {string}") do |email, role, society|
  membership = membership_for(email, society)

  expect(membership).not_to be_nil
  expect(membership.role).to eq(role)
end

Then("{string} should still be an {string} of {string}") do |email, role, society|
  membership = membership_for(email, society)

  expect(membership).not_to be_nil
  expect(membership.role).to eq(role)
end

Then("{string} should not be a member of {string}") do |email, society|
  expect(membership_for(email, society)).to be_nil
end

Then("the society {string} should have {int} members") do |society, count|
  expect(society_named(society).memberships.count).to eq(count)
end
