require "rails_helper"

RSpec.describe Claims::Reject do
  let(:society) { create(:society, budget_cents: 100_000) }
  let(:claimant) { create(:user) }
  let(:officer) { create(:user) }
  let(:claim) { create(:claim, society: society, claimant: claimant, amount_cents: 45_000) }

  before do
    create(:membership, user: claimant, society: society, role: :member)
    create(:membership, user: officer, society: society, role: :officer)
  end

  it "rejects the claim and records the note" do
    result = described_class.call(claim: claim, reviewer: officer, decision_note: "Missing itemised receipt")

    expect(result).to eq(claim)
    claim.reload
    expect(claim.status).to eq("rejected")
    expect(claim.reviewer).to eq(officer)
    expect(claim.decision_note).to eq("Missing itemised receipt")
    expect(claim.reviewed_at).to be_present
  end

  it "does not write a budget entry" do
    described_class.call(claim: claim, reviewer: officer, decision_note: "Not budgeted")

    expect(BudgetEntry.count).to eq(0)
    expect(society.reload.available_balance_cents).to eq(100_000)
  end

  it "requires a decision note" do
    expect do
      described_class.call(claim: claim, reviewer: officer, decision_note: "   ")
    end.to raise_error(Claims::InvalidTransition, /A rejection needs a decision note/)

    expect(claim.reload.status).to eq("submitted")
  end

  it "refuses self rejection (BR-2)" do
    own_claim = create(:claim, society: society, claimant: officer, claimant_role: :officer)

    expect do
      described_class.call(claim: own_claim, reviewer: officer, decision_note: "No")
    end.to raise_error(Claims::SelfReview)

    expect(own_claim.reload.status).to eq("submitted")
  end

  it "refuses a member reviewer (BR-6)" do
    expect do
      described_class.call(claim: claim, reviewer: claimant, decision_note: "No")
    end.to raise_error(Claims::NotAuthorized)

    expect(claim.reload.status).to eq("submitted")
  end

  it "refuses to reject an already approved claim" do
    approved = create(:claim, :approved, society: society, claimant: claimant)

    expect do
      described_class.call(claim: approved, reviewer: officer, decision_note: "Too late")
    end.to raise_error(Claims::AlreadyReviewed)

    expect(approved.reload.status).to eq("approved")
  end

  it "can reject a revised claim" do
    rejected = create(:claim, :rejected, society: society, claimant: claimant)
    revised = Claims::Revise.call(claim: rejected, actor: claimant, attributes: { amount: "40.00" })

    described_class.call(claim: revised, reviewer: officer, decision_note: "Still not itemised")

    expect(revised.reload.status).to eq("rejected")
    expect(rejected.reload.status).to eq("rejected")
  end
end
