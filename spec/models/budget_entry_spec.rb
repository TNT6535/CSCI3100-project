require "rails_helper"

RSpec.describe BudgetEntry do
  let(:society) { create(:society, budget_cents: 100_000) }
  let(:claim) { create(:claim, society: society, amount_cents: 30_000) }
  let(:officer) { create(:user) }

  before { create(:membership, user: officer, society: society, role: :officer) }

  def entry(**attributes)
    build(:budget_entry, claim: claim, society: society, approved_by: officer, **attributes)
  end

  it "is valid as a negative debit" do
    expect(entry(amount_cents: -30_000)).to be_valid
  end

  it "requires a negative amount (debits only)" do
    positive = entry(amount_cents: 30_000)
    zero = entry(amount_cents: 0)

    expect(positive).not_to be_valid
    expect(positive.errors[:amount_cents]).to be_present
    expect(zero).not_to be_valid
  end

  it "requires an approval timestamp" do
    expect(entry(approved_at: nil)).not_to be_valid
  end

  it "allows only one ledger row per claim" do
    create(:budget_entry, claim: claim, society: society, approved_by: officer, amount_cents: -30_000)

    duplicate = entry(amount_cents: -30_000)
    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:claim_id]).to include("already has a budget entry")
  end

  it "requires the entry to belong to the claim's society" do
    other_society = create(:society)

    mismatched = build(:budget_entry, claim: claim, society: other_society,
                                     approved_by: officer, amount_cents: -30_000)

    expect(mismatched).not_to be_valid
    expect(mismatched.errors[:society]).to include("must match the claim's society")
  end

  it "reduces the available balance of the society" do
    create(:budget_entry, claim: claim, society: society, approved_by: officer, amount_cents: -30_000)

    expect(society.reload.available_balance_cents).to eq(70_000)
  end
end
