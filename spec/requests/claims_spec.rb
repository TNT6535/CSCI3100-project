require "rails_helper"

RSpec.describe "Claims", type: :request do
  let(:people) { society_with_people }
  let(:society) { people[:society] }
  let(:officer) { people[:officer] }
  let(:member) { people[:member] }
  let(:other_member) { people[:other_member] }

  describe "GET /societies/:society_slug/claims" do
    it "requires a signed-in user" do
      get society_claims_path(society)

      expect(response).to redirect_to(login_path)
    end

    it "shows members only their own claims" do
      create(:claim, society: society, claimant: member, title: "My own claim")
      create(:claim, society: society, claimant: other_member, title: "Other member claim")
      sign_in(member)

      get society_claims_path(society)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("My own claim")
      expect(response.body).not_to include("Other member claim")
    end

    it "shows officers every claim of their society" do
      create(:claim, society: society, claimant: member, title: "My own claim")
      create(:claim, society: society, claimant: other_member, title: "Other member claim")
      sign_in(officer)

      get society_claims_path(society)

      expect(response.body).to include("My own claim", "Other member claim")
    end

    it "returns 404 for a society the user does not belong to" do
      other_society = create(:society)
      sign_in(member)

      get society_claims_path(other_society)

      expect(response).to have_http_status(:not_found)
    end

    describe "filters" do
      before do
        create(:claim, society: society, claimant: member, title: "MTR fare",
                       category: :transportation, amount_cents: 25_000,
                       spent_on: Date.current - 3)
        create(:claim, society: society, claimant: other_member, title: "Printer ink",
                       category: :supplies, amount_cents: 30_000,
                       spent_on: Date.current - 1)
        create(:claim, :rejected, society: society, claimant: member, title: "Spare projector",
                                  category: :equipment, amount_cents: 90_000,
                                  decision_note: "Not budgeted")
        sign_in(officer)
      end

      it "filters by status" do
        get society_claims_path(society), params: { status: "rejected" }

        expect(response.body).to include("Spare projector")
        expect(response.body).not_to include("MTR fare")
      end

      it "filters by category" do
        get society_claims_path(society), params: { category: "supplies" }

        expect(response.body).to include("Printer ink")
        expect(response.body).not_to include("MTR fare")
      end

      it "searches titles and descriptions" do
        get society_claims_path(society), params: { q: "printer" }

        expect(response.body).to include("Printer ink")
        expect(response.body).not_to include("MTR fare")
      end

      it "filters by claimant name" do
        get society_claims_path(society), params: { claimant: other_member.name }

        expect(response.body).to include("Printer ink")
        expect(response.body).not_to include("MTR fare")
      end

      it "filters by amount range" do
        get society_claims_path(society), params: { min_amount: "200.00", max_amount: "300.00" }

        expect(response.body).to include("MTR fare")
        expect(response.body).not_to include("Spare projector")
      end

      it "filters by date range" do
        get society_claims_path(society), params: { from: (Date.current - 2).to_s }

        expect(response.body).to include("Printer ink")
        expect(response.body).not_to include("MTR fare")
      end

      it "shows an empty state when nothing matches" do
        get society_claims_path(society), params: { q: "does-not-exist" }

        expect(response.body).to include("No claims match your filters")
      end
    end
  end

  describe "GET /societies/:society_slug/claims/:id" do
    it "shows the claimant their own claim" do
      claim = create(:claim, society: society, claimant: member, title: "Visible claim")
      sign_in(member)

      get society_claim_path(society, claim)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Visible claim")
    end

    it "hides another member's claim behind a 404" do
      claim = create(:claim, society: society, claimant: other_member)
      sign_in(member)

      get society_claim_path(society, claim)

      expect(response).to have_http_status(:not_found)
    end

    it "hides a claim of another society from an officer" do
      other_society = create(:society)
      outsider = create(:user)
      create(:membership, user: outsider, society: other_society, role: :officer)
      claim = create(:claim, society: other_society, claimant: outsider)
      sign_in(officer)

      get society_claim_path(other_society, claim)

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "POST /societies/:society_slug/claims" do
    def valid_claim_params
      {
        claim: {
          title: "New team lunch",
          description: "Demo expense",
          category: "meals",
          amount: "12.50",
          spent_on: Date.current.to_s,
          receipt_reference: "receipt-new.pdf"
        }
      }
    end

    it "creates a submitted claim for the current user" do
      sign_in(member)

      expect do
        post society_claims_path(society), params: valid_claim_params
      end.to change(Claim, :count).by(1)

      claim = Claim.order(:id).last
      expect(claim.society).to eq(society)
      expect(claim.claimant).to eq(member)
      expect(claim.status).to eq("submitted")
      expect(claim.amount_cents).to eq(1_250)
      expect(response).to redirect_to(society_claim_path(society, claim))
    end

    it "rejects invalid input with 422 and persists nothing" do
      sign_in(member)

      expect do
        post society_claims_path(society), params: valid_claim_params.deep_merge(claim: { amount: "0" })
      end.not_to change(Claim, :count)

      expect(response).to have_http_status(422)
      expect(response.body).to include("Amount must be greater than 0")
    end

    it "returns 404 for another society" do
      other_society = create(:society)
      sign_in(member)

      expect do
        post society_claims_path(other_society), params: valid_claim_params
      end.not_to change(Claim, :count)

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "PATCH /societies/:society_slug/claims/:id" do
    it "lets the claimant correct a submitted claim" do
      claim = create(:claim, society: society, claimant: member, amount_cents: 12_000)
      sign_in(member)

      patch society_claim_path(society, claim), params: { claim: { amount: "110.00" } }

      expect(response).to redirect_to(society_claim_path(society, claim))
      expect(claim.reload.amount_cents).to eq(11_000)
      expect(claim.status).to eq("submitted")
    end

    it "refuses to edit an approved claim (BR-5)" do
      claim = create(:claim, :approved, society: society, claimant: member, amount_cents: 20_000)
      sign_in(member)

      patch society_claim_path(society, claim), params: { claim: { amount: "1.00" } }

      expect(response).to have_http_status(:redirect)
      follow_redirect!
      expect(response.body).to include("Approved claims cannot be edited")
      expect(claim.reload.amount_cents).to eq(20_000)
    end

    it "returns 404 when a member edits another member's claim" do
      claim = create(:claim, society: society, claimant: other_member)
      sign_in(member)

      patch society_claim_path(society, claim), params: { claim: { title: "Hijacked" } }

      expect(response).to have_http_status(:not_found)
      expect(claim.reload.title).not_to eq("Hijacked")
    end

    it "lets an officer see but not edit another member's submitted claim" do
      claim = create(:claim, society: society, claimant: member, title: "Original title")
      sign_in(officer)

      patch society_claim_path(society, claim), params: { claim: { title: "Officer edit" } }

      expect(response).to have_http_status(:redirect)
      follow_redirect!
      expect(response.body).to include("Only the claimant can edit a submitted claim")
      expect(claim.reload.title).to eq("Original title")
    end
  end

  describe "GET /societies/:society_slug/claims/:id/edit" do
    it "renders the form for the claimant" do
      claim = create(:claim, society: society, claimant: member)
      sign_in(member)

      get edit_society_claim_path(society, claim)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Save changes")
    end

    it "redirects for an approved claim" do
      claim = create(:claim, :approved, society: society, claimant: member)
      sign_in(member)

      get edit_society_claim_path(society, claim)

      expect(response).to have_http_status(:redirect)
      follow_redirect!
      expect(response.body).to include("Approved claims cannot be edited")
    end
  end
end
