# Demo seed data for the course demonstration.
#
# All societies, people, receipts and amounts are fictional. The budgets are
# simulated and no real payment is ever made.
#
# Run with: bin/rails db:seed
# Demo password for every account: password123

puts "Seeding demo data..."

# Start from a clean slate so the seed can be run repeatedly.
[BudgetEntry, Claim, Membership, User, Society].each(&:delete_all)

def seed_user(name:, email:, platform_admin: false)
  User.create!(
    name: name,
    email: email,
    password: "password123",
    password_confirmation: "password123",
    platform_admin: platform_admin
  )
end

def seed_membership(user:, society:, role:)
  Membership.create!(user: user, society: society, role: role)
end

def seed_claim(society:, claimant:, title:, category:, amount:, spent_on:, receipt:, description: nil)
  Claim.create!(
    society: society,
    claimant: claimant,
    title: title,
    description: description,
    category: category,
    amount_cents: Money.to_cents(amount),
    spent_on: spent_on,
    receipt_reference: receipt
  )
end

# ---------------------------------------------------------------------------
# Societies (organizations / tenants)
# ---------------------------------------------------------------------------
cs = Society.create!(
  name: "Computer Science Society",
  slug: "cs-society",
  description: "Student-run society for computer science undergraduates at the demo university.",
  budget_cents: Money.to_cents("1,000.00")
)

biz = Society.create!(
  name: "Business Society",
  slug: "business-society",
  description: "Student-run society for business students at the demo university.",
  budget_cents: Money.to_cents("800.00")
)

# ---------------------------------------------------------------------------
# People and roles
# ---------------------------------------------------------------------------
olivia = seed_user(name: "Olivia Officer", email: "olivia@example.com")
alice  = seed_user(name: "Alice Chan",     email: "alice@example.com")
ben    = seed_user(name: "Ben Wong",       email: "ben@example.com")

owen  = seed_user(name: "Owen Officer", email: "owen@example.com")
carol = seed_user(name: "Carol Lee",    email: "carol@example.com")
dan   = seed_user(name: "Dan Ho",       email: "dan@example.com")

# Platform administrator: maintains demo data, never part of claim approval.
seed_user(name: "Demo Administrator", email: "admin@example.com", platform_admin: true)

seed_membership(user: olivia, society: cs, role: :officer)
seed_membership(user: alice,  society: cs, role: :member)
seed_membership(user: ben,    society: cs, role: :member)

seed_membership(user: owen,  society: biz, role: :officer)
seed_membership(user: carol, society: biz, role: :member)
seed_membership(user: dan,   society: biz, role: :member)

# ---------------------------------------------------------------------------
# Computer Science Society claims
# ---------------------------------------------------------------------------
seed_claim(
  society: cs, claimant: alice,
  title: "MTR fare to campus", category: :transportation, amount: "250.00",
  spent_on: Date.current - 3, receipt: "receipt-001.pdf",
  description: "Return trip for the society recruitment booth."
)

printer = seed_claim(
  society: cs, claimant: ben,
  title: "Printer ink for the lab", category: :supplies, amount: "300.00",
  spent_on: Date.current - 10, receipt: "receipt-002.pdf",
  description: "Two ink cartridges for the lab printer."
)
Claims::Approve.call(claim: printer, reviewer: olivia, decision_note: "Needed for the open lab.")

banner = seed_claim(
  society: cs, claimant: alice,
  title: "Banner printing", category: :supplies, amount: "120.00",
  spent_on: Date.current - 7, receipt: "receipt-003.pdf",
  description: "Vinyl banner for the society fair."
)
Claims::Approve.call(claim: banner, reviewer: olivia)

dinner = seed_claim(
  society: cs, claimant: alice,
  title: "Team dinner at the canteen", category: :meals, amount: "450.00",
  spent_on: Date.current - 5, receipt: "receipt-004.pdf",
  description: "End-of-term dinner for the organising committee."
)
Claims::Reject.call(claim: dinner, reviewer: olivia, decision_note: "Missing itemised receipt.")

# The rejected dinner is revised into a new 'revised' claim for a smaller amount.
Claims::Revise.call(
  claim: dinner,
  actor: alice,
  attributes: { amount: "380.00", receipt_reference: "receipt-004-itemised.pdf" }
)

seed_claim(
  society: cs, claimant: ben,
  title: "Projector rental", category: :equipment, amount: "600.00",
  spent_on: Date.current - 1, receipt: "receipt-005.pdf",
  description: "Projector hire for the tech talk."
)

# ---------------------------------------------------------------------------
# Business Society claims
# ---------------------------------------------------------------------------
lunch = seed_claim(
  society: biz, claimant: carol,
  title: "Team-building lunch", category: :meals, amount: "200.00",
  spent_on: Date.current - 6, receipt: "receipt-101.pdf",
  description: "Lunch for the case competition team."
)
Claims::Approve.call(claim: lunch, reviewer: owen, decision_note: "Approved for the competition team.")

seed_claim(
  society: biz, claimant: dan,
  title: "Marketing flyers", category: :supplies, amount: "150.00",
  spent_on: Date.current - 4, receipt: "receipt-102.pdf",
  description: "Printed flyers for the career fair."
)

taxi = seed_claim(
  society: biz, claimant: carol,
  title: "Conference taxi", category: :transportation, amount: "80.00",
  spent_on: Date.current - 8, receipt: "receipt-103.pdf",
  description: "Taxi to the venue (not budgeted)."
)
Claims::Reject.call(claim: taxi, reviewer: owen, decision_note: "Not in this term's budget.")

Claims::Revise.call(
  claim: taxi,
  actor: carol,
  attributes: { amount: "60.00", receipt_reference: "receipt-103-split.pdf" }
)

# The demo database is intentionally small: every seeded claim above exists so
# that both an officer and a member have something to look at on first sign-in.

puts <<~SUMMARY
  Seeded:
    #{Society.count} societies, #{User.count} users, #{Membership.count} memberships
    #{Claim.count} claims, #{BudgetEntry.count} budget ledger entries

  Demo accounts (password: password123)
    Officer  olivia@example.com  (Computer Science Society)
    Member   alice@example.com   (Computer Science Society)
    Member   ben@example.com     (Computer Science Society)
    Officer  owen@example.com    (Business Society)
    Member   carol@example.com   (Business Society)
    Member   dan@example.com     (Business Society)
SUMMARY
