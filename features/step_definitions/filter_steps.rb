# Steps for the search and filter form on the claims list.
When("I filter claims by status {string}") do |status|
  select status.humanize, from: "Status"
  click_button "Apply filters"
end

When("I filter claims by category {string}") do |category|
  select category.humanize, from: "Category"
  click_button "Apply filters"
end

When("I filter claims by claimant {string}") do |name|
  fill_in "Claimant", with: name
  click_button "Apply filters"
end

When("I filter claims by amount from {string} to {string}") do |minimum, maximum|
  fill_in "Min amount", with: minimum
  fill_in "Max amount", with: maximum
  click_button "Apply filters"
end

When("I search claims for {string}") do |term|
  fill_in "Search", with: term
  click_button "Apply filters"
end
