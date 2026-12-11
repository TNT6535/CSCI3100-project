require "rails_helper"

RSpec.describe "Claim revisions", type: :request do
  let(:people) { society_with_people }
  let(:society) { people[:society] }
  let(:officer) { people[:officer] }
  let(:member) { people[:member] }
  let(:other_member) { people[:other_member] }

  let!(:rejected) do
    create(:claim, :rejected, society: society, claimant: member,
                              amount_cents: 45_000, decision_note: "Missing itemised receipt")
  end

  describe "GET /claims/:id/revise" do
    it "renders the prefilled revision form for the claimant" do
      sign_in(member)

      get new_revision_society_claim_path(society, rejected)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Revise and resubmit")
      expect(response.body).to include("Missing itemised receipt")
      expect(response.body).to include("Resubmit revised claim")
    end

    it "redirects for an approved claim (BR-5)" do
      approved = create(:claim, :approved, society: society, claimant: member)
      sign_in(member)

      get new_revision_society_claim_path(society, approved)

      expect(response).to have_http_status(:redirect)
      follow_redirect!
      expect(response.body).to include("Approved claims cannot be revised")
    end

    it "returns 404 for another member's claim" do
      sign_in(other_member)

      get new_revision_society_claim_path(society, rejected)

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "POST /claims/:id/revise" do
    it "creates a new revised claim and keeps the rejected one" do
      sign_in(member)

      expect do
        post revision_society_claim_path(society, rejected),
             params: { claim: { amount: "300.00", receipt_reference: "itemised.pdf" } }
      end.to change(Claim, :count).by(1)

      revised = Claim.order(:id).last
      expect(response).to redirect_to(society_claim_path(society, revised))
      expect(revised.status).to eq("revised")
      expect(revised.revision_number).to eq(2)
      expect(revised.previous_claim).to eq(rejected)
      expect(revised.amount_cents).to eq(30_000)
      expect(revised.receipt_reference).to eq("itemised.pdf")
      expect(rejected.reload.status).to eq("rejected")
    end

    it "re-renders the form with 422 when the revision input is invalid" do
      sign_in(member)

      expect do
        post revision_society_claim_path(society, rejected), params: { claim: { amount: "0" } }
      end.not_to change(Claim, :count)

      expect(response).to have_http_status(422)
      expect(response.body).to include("Amount must be greater than 0")
    end

    it "refuses a second revision of the same claim" do
      sign_in(member)
      post revision_society_claim_path(society, rejected), params: { claim: { amount: "300.00" } }

      expect do
        post revision_society_claim_path(society, rejected), params: { claim: { amount: "100.00" } }
      end.not_to change(Claim, :count)

      follow_redirect!
      expect(response.body).to include("already been revised")
    end

    it "refuses an officer who is not the claimant" do
      sign_in(officer)

      expect do
        post revision_society_claim_path(society, rejected), params: { claim: { amount: "300.00" } }
      end.not_to change(Claim, :count)

      follow_redirect!
      expect(response.body).to include("Only the claimant can revise this claim")
    end

    it "returns 404 for a member trying to revise another member's claim" do
      sign_in(other_member)

      post revision_society_claim_path(society, rejected), params: { claim: { amount: "300.00" } }

      expect(response).to have_http_status(:not_found)
    end
  end
end
