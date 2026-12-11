require "rails_helper"

RSpec.describe "Claim reviews", type: :request do
  let(:people) { society_with_people }
  let(:society) { people[:society] }
  let(:officer) { people[:officer] }
  let(:member) { people[:member] }
  let(:other_member) { people[:other_member] }

  describe "POST /claims/:id/approve" do
    it "approves a pending claim and debits the budget once" do
      claim = create(:claim, society: society, claimant: member, amount_cents: 30_000)
      sign_in(officer)

      post approve_society_claim_path(society, claim)

      expect(response).to redirect_to(society_claim_path(society, claim))
      expect(claim.reload.status).to eq("approved")
      expect(claim.reviewer).to eq(officer)
      expect(BudgetEntry.where(claim_id: claim.id).count).to eq(1)
      expect(society.reload.available_balance_cents).to eq(70_000)
    end

    it "returns 403 when a member tries to approve (BR-6)" do
      claim = create(:claim, society: society, claimant: member)
      sign_in(member)

      post approve_society_claim_path(society, claim)

      expect(response).to have_http_status(:forbidden)
      expect(response.body).to include("Only officers can review claims")
      expect(claim.reload.status).to eq("submitted")
      expect(BudgetEntry.count).to eq(0)
    end

    it "refuses self approval by an officer (BR-2)" do
      claim = create(:claim, society: society, claimant: officer, claimant_role: :officer)
      sign_in(officer)

      post approve_society_claim_path(society, claim)

      expect(response).to have_http_status(:redirect)
      follow_redirect!
      expect(response.body).to include("You cannot approve or reject your own claim")
      expect(claim.reload.status).to eq("submitted")
      expect(BudgetEntry.count).to eq(0)
    end

    it "refuses an approval that exceeds the available balance (BR-4)" do
      create(:budget_entry, claim: create(:claim, society: society, claimant: member, amount_cents: 90_000),
                            society: society, approved_by: officer, amount_cents: -90_000)
      claim = create(:claim, society: society, claimant: member, amount_cents: 30_000)
      sign_in(officer)

      post approve_society_claim_path(society, claim)

      expect(response).to have_http_status(:redirect)
      follow_redirect!
      expect(response.body).to include("exceeds the available balance")
      expect(claim.reload.status).to eq("submitted")
      expect(BudgetEntry.where(claim_id: claim.id)).to be_empty
    end

    it "never writes a second ledger entry (BR-3)" do
      claim = create(:claim, society: society, claimant: member, amount_cents: 30_000)
      Claims::Approve.call(claim: claim, reviewer: officer)
      sign_in(officer)

      post approve_society_claim_path(society, claim)

      follow_redirect!
      expect(response.body).to include("already been reviewed")
      expect(BudgetEntry.where(claim_id: claim.id).count).to eq(1)
      expect(society.reload.available_balance_cents).to eq(70_000)
    end

    it "returns 404 for a claim in another society" do
      other_society = create(:society)
      other_officer = create(:user)
      create(:membership, user: other_officer, society: other_society, role: :officer)
      claim = create(:claim, society: other_society, claimant: other_officer)
      sign_in(officer)

      post approve_society_claim_path(other_society, claim)

      expect(response).to have_http_status(:not_found)
      expect(claim.reload.status).to eq("submitted")
    end
  end

  describe "POST /claims/:id/reject" do
    it "rejects a claim with a decision note and keeps the budget untouched" do
      claim = create(:claim, society: society, claimant: member, amount_cents: 45_000)
      sign_in(officer)

      post reject_society_claim_path(society, claim), params: { decision: { note: "Missing itemised receipt" } }

      expect(response).to redirect_to(society_claim_path(society, claim))
      expect(claim.reload.status).to eq("rejected")
      expect(claim.decision_note).to eq("Missing itemised receipt")
      expect(BudgetEntry.count).to eq(0)
      expect(society.reload.available_balance_cents).to eq(100_000)
    end

    it "refuses a rejection without a note" do
      claim = create(:claim, society: society, claimant: member)
      sign_in(officer)

      post reject_society_claim_path(society, claim), params: { decision: { note: "" } }

      follow_redirect!
      expect(response.body).to include("A rejection needs a decision note")
      expect(claim.reload.status).to eq("submitted")
    end

    it "returns 403 when a member tries to reject" do
      claim = create(:claim, society: society, claimant: member)
      sign_in(member)

      post reject_society_claim_path(society, claim), params: { decision: { note: "No" } }

      expect(response).to have_http_status(:forbidden)
      expect(claim.reload.status).to eq("submitted")
    end

    it "returns 404 for a member trying to reject another member's claim" do
      claim = create(:claim, society: society, claimant: other_member)
      sign_in(member)

      post reject_society_claim_path(society, claim), params: { decision: { note: "No" } }

      expect(response).to have_http_status(:not_found)
      expect(claim.reload.status).to eq("submitted")
    end
  end
end
