# Setup steps: societies, people, memberships and pre-existing claims.
Given("a society named {string} with a budget of {string}") do |name, budget|
  create_society(name, budget)
end

Given("a member named {string} with email {string} in {string}") do |name, email, society|
  create_person(name: name, email: email, society: society_named(society), role: :member)
end

Given("an officer named {string} with email {string} in {string}") do |name, email, society|
  create_person(name: name, email: email, society: society_named(society), role: :officer)
end

Given("a user named {string} with email {string}") do |name, email|
  create_person(name: name, email: email)
end

# A claim that is waiting for an officer decision.
Given("a submitted claim {string} for {string} by {string}") do |title, amount, email|
  create_claim(title: title, amount: amount, email: email)
end

Given("a submitted claim {string} for {string} by {string} in category {string}") do |title, amount, email, category|
  create_claim(title: title, amount: amount, email: email, category: category)
end

# A claim approved by an officer of the same society (writes one ledger row).
Given("an approved claim {string} for {string} by {string}") do |title, amount, email|
  claim = create_claim(title: title, amount: amount, email: email)
  reviewer = officer_for(claim.society, exclude: claim.claimant)
  Claims::Approve.call(claim: claim, reviewer: reviewer)
end

# A rejected claim, decided by an officer of the same society (no ledger row).
Given("a rejected claim {string} for {string} by {string} with the note {string}") do |title, amount, email, note|
  claim = create_claim(title: title, amount: amount, email: email)
  reviewer = officer_for(claim.society, exclude: claim.claimant)
  Claims::Reject.call(claim: claim, reviewer: reviewer, decision_note: note)
end

Given("a rejected claim {string} for {string} by {string} in category {string} with the note {string}") do |title, amount, email, category, note|
  claim = create_claim(title: title, amount: amount, email: email, category: category)
  reviewer = officer_for(claim.society, exclude: claim.claimant)
  Claims::Reject.call(claim: claim, reviewer: reviewer, decision_note: note)
end
