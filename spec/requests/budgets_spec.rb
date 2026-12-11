require "rails_helper"

RSpec.describe "Budgets", type: :request do
  let(:people) { society_with_people }
  let(:society) { people[:society] }
  let(:officer) { people[:officer] }
  let(:member) { people[:member] }

  describe "GET /societies/:society_slug/budget" do
    it "requires a signed-in user" do
      get society_budget_path(society)

      expect(response).to redirect_to(login_path)
    end

    it "shows the allocation and the approval ledger to any member" do
      claim = create(:claim, society: society, claimant: member, amount_cents: 30_000, title: "Ledger claim")
      Claims::Approve.call(claim: claim, reviewer: officer)
      sign_in(member)

      get society_budget_path(society)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("$1,000.00")   # allocated
      expect(response.body).to include("$300.00")     # approved
      expect(response.body).to include("$700.00")     # available
      expect(response.body).to include("Ledger claim")
    end

    it "returns 404 for a society the user does not belong to" do
      other_society = create(:society)
      sign_in(member)

      get society_budget_path(other_society)

      expect(response).to have_http_status(:not_found)
    end

    it "shows an empty ledger message before any approval" do
      sign_in(member)

      get society_budget_path(society)

      expect(response.body).to include("No claims have been approved yet")
    end
  end
end
