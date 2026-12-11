require "rails_helper"

RSpec.describe Claims::Approve do
  let(:society) { create(:society, budget_cents: 100_000) }
  let(:claimant) { create(:user) }
  let(:officer) { create(:user) }
  let(:claim) { create(:claim, society: society, claimant: claimant, amount_cents: 30_000) }

  before do
    create(:membership, user: claimant, society: society, role: :member)
    create(:membership, user: officer, society: society, role: :officer)
  end

  describe "successful approval" do
    it "marks the claim approved and records the reviewer" do
      described_class.call(claim: claim, reviewer: officer, decision_note: "Looks fine")

      claim.reload
      expect(claim.status).to eq("approved")
      expect(claim.reviewer).to eq(officer)
      expect(claim.reviewed_at).to be_present
      expect(claim.decision_note).to eq("Looks fine")
    end

    it "writes exactly one negative ledger entry" do
      entry = described_class.call(claim: claim, reviewer: officer)

      expect(entry.amount_cents).to eq(-30_000)
      expect(entry.approved_by).to eq(officer)
      expect(entry.society).to eq(society)
      expect(claim.reload.budget_entry).to eq(entry)
      expect(BudgetEntry.where(claim_id: claim.id).count).to eq(1)
    end

    it "reduces the available balance exactly once" do
      described_class.call(claim: claim, reviewer: officer)

      expect(society.reload.spent_cents).to eq(30_000)
      expect(society.available_balance_cents).to eq(70_000)
    end

    it "approves a revised claim as well" do
      rejected = create(:claim, :rejected, society: society, claimant: claimant, amount_cents: 12_000)
      revised = Claims::Revise.call(claim: rejected, actor: claimant, attributes: { amount: "10.00" })

      described_class.call(claim: revised, reviewer: officer)

      expect(revised.reload.status).to eq("approved")
      expect(society.reload.available_balance_cents).to eq(99_000)
    end
  end

  describe "business rule failures" do
    it "refuses self approval (BR-2) and changes nothing" do
      own_claim = create(:claim, society: society, claimant: officer, claimant_role: :officer,
                                amount_cents: 30_000)

      expect do
        described_class.call(claim: own_claim, reviewer: officer)
      end.to raise_error(Claims::SelfReview, /cannot approve or reject your own claim/)

      expect(own_claim.reload.status).to eq("submitted")
      expect(own_claim.budget_entry).to be_nil
      expect(BudgetEntry.count).to eq(0)
    end

    it "refuses a second approval without a second ledger entry (BR-3)" do
      described_class.call(claim: claim, reviewer: officer)

      expect do
        described_class.call(claim: claim.reload, reviewer: officer)
      end.to raise_error(Claims::AlreadyReviewed, /already been reviewed/)

      expect(BudgetEntry.where(claim_id: claim.id).count).to eq(1)
      expect(society.reload.available_balance_cents).to eq(70_000)
    end

    it "refuses an approval beyond the available balance (BR-4)" do
      create(:budget_entry, claim: create(:claim, society: society, claimant: claimant, amount_cents: 90_000),
                            society: society, approved_by: officer, amount_cents: -90_000)

      expect do
        described_class.call(claim: claim, reviewer: officer)
      end.to raise_error(Claims::InsufficientBudget, /exceeds the available balance/)

      expect(claim.reload.status).to eq("submitted")
      expect(BudgetEntry.where(claim_id: claim.id)).to be_empty
      expect(society.reload.available_balance_cents).to eq(10_000)
    end

    it "allows an approval for exactly the remaining balance" do
      create(:budget_entry, claim: create(:claim, society: society, claimant: claimant, amount_cents: 70_000),
                            society: society, approved_by: officer, amount_cents: -70_000)

      described_class.call(claim: claim, reviewer: officer)

      expect(society.reload.available_balance_cents).to eq(0)
    end

    it "refuses a reviewer who is not an officer (BR-6)" do
      member = create(:user)
      create(:membership, user: member, society: society, role: :member)

      expect do
        described_class.call(claim: claim, reviewer: member)
      end.to raise_error(Claims::NotAuthorized, /Only officers can review claims/)

      expect(claim.reload.status).to eq("submitted")
    end

    it "refuses an officer of a different society" do
      other_society = create(:society)
      outsider = create(:user)
      create(:membership, user: outsider, society: other_society, role: :officer)

      expect do
        described_class.call(claim: claim, reviewer: outsider)
      end.to raise_error(Claims::NotAuthorized)
    end
  end
end
