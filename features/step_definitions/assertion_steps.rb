# Assertions about the rendered page and about persisted records.
Then("I should see {string}") do |text|
  expect(page).to have_content(text)
end

Then("I should not see {string}") do |text|
  expect(page).not_to have_content(text)
end

Then("I should be on the sign in page") do
  expect(page).to have_current_path(login_path, ignore_query: true)
  expect(page).to have_content("Sign in")
end

Then("I should be denied access") do
  expect(page.status_code).to be_in([403, 404])
end

# --- Claims -----------------------------------------------------------------

Then("the claim {string} should have status {string}") do |title, status|
  expect(latest_claim(title).status).to eq(status.downcase)
end

Then("the latest claim {string} should have status {string}") do |title, status|
  expect(latest_claim(title).status).to eq(status.downcase)
end

Then("the claim {string} should still have status {string}") do |title, status|
  expect(latest_claim(title).status).to eq(status.downcase)
end

Then("the original claim {string} should still have status {string}") do |title, status|
  expect(original_claim(title).reload.status).to eq(status.downcase)
end

Then("the claim {string} should have amount {string}") do |title, amount|
  expect(latest_claim(title).amount_cents).to eq(Money.to_cents(amount))
end

Then("the latest claim {string} should have amount {string}") do |title, amount|
  expect(latest_claim(title).amount_cents).to eq(Money.to_cents(amount))
end

Then("the claim {string} should still have amount {string}") do |title, amount|
  expect(latest_claim(title).reload.amount_cents).to eq(Money.to_cents(amount))
end

Then("the claim {string} should belong to {string}") do |title, society|
  expect(latest_claim(title).society.name).to eq(society)
end

Then("the claim {string} should be claimed by {string}") do |title, email|
  expect(latest_claim(title).claimant.email).to eq(email)
end

Then("the claim {string} should be reviewed by {string}") do |title, email|
  expect(latest_claim(title).reviewer.email).to eq(email)
end

Then("the claim {string} should have the decision note {string}") do |title, note|
  expect(latest_claim(title).decision_note).to eq(note)
end

Then("the claim {string} should not exist") do |title|
  expect(Claim.exists?(title: title)).to be(false)
end

Then("the latest claim {string} should have revision number {int}") do |title, number|
  expect(latest_claim(title).revision_number).to eq(number)
end

Then("the latest claim {string} should be a revision of the original claim {string}") do |title, original_title|
  expect(latest_claim(title).previous_claim).to eq(original_claim(original_title))
end

Then("the latest claim {string} should have receipt {string}") do |title, receipt|
  expect(latest_claim(title).receipt_reference).to eq(receipt)
end

# --- Budget -----------------------------------------------------------------

Then("the society {string} should have {int} budget entries") do |society, count|
  expect(society_named(society).budget_entries.count).to eq(count)
end

Then("the society {string} should have {int} budget entry") do |society, count|
  expect(society_named(society).budget_entries.count).to eq(count)
end

Then("the available balance of {string} should be {string}") do |society, amount|
  expect(society_named(society).available_balance_cents).to eq(Money.to_cents(amount))
end
