# Steps that exercise the claim workflow through the web UI, plus one helper
# that sends a raw POST to prove the server enforces the same rules when the
# buttons are not shown (direct request / direct URL requirement).

When("I submit a claim with:") do |table|
  visit new_society_claim_path(current_society)
  fill_claim_form(table)
  click_button "Submit claim"
end

When("I submit a claim dated {string} with:") do |relative, table|
  visit new_society_claim_path(current_society)
  fill_claim_form(table, exclude: ["spent_on"])
  fill_in "Date spent", with: relative_date(relative)
  click_button "Submit claim"
end

When("I approve the claim {string}") do |title|
  claim = latest_claim(title)
  visit society_claim_path(claim.society, claim)
  click_button "Approve claim"
end

When("I reject the claim {string} with the note {string}") do |title, note|
  claim = latest_claim(title)
  visit society_claim_path(claim.society, claim)
  fill_in "Decision note (required)", with: note
  click_button "Reject claim"
end

When("I revise the claim {string} with:") do |title, table|
  claim = revisable_claim(title)
  visit new_revision_society_claim_path(claim.society, claim)
  fill_claim_form(table, exclude: ["spent_on"])
  click_button "Resubmit revised claim"
end

When("I edit the claim {string} with:") do |title, table|
  claim = latest_claim(title)
  visit edit_society_claim_path(claim.society, claim)
  fill_claim_form(table, exclude: ["spent_on"])
  click_button "Save changes"
end

When("I try to edit the claim {string} with:") do |title, _table|
  claim = latest_claim(title)
  visit edit_society_claim_path(claim.society, claim)
end

When("I try to revise the claim {string} with:") do |title, _table|
  claim = latest_claim(title)
  visit new_revision_society_claim_path(claim.society, claim)
end

# A direct POST, as if the user crafted the request themselves. Capybara's
# rack-test driver follows the redirect, so flash messages can be asserted.
When("I send a direct approval request for the claim {string}") do |title|
  claim = latest_claim(title)
  page.driver.submit(:post, approve_society_claim_path(claim.society, claim), {})
end
