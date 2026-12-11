require "rails_helper"

RSpec.describe "Organization isolation", type: :request do
  let!(:society_a) { create(:society, name: "Society A") }
  let!(:society_b) { create(:society, name: "Society B") }

  let!(:alice) { create(:user, name: "Alice A") }
  let!(:olivia) { create(:user, name: "Olivia A") }
  let!(:ben) { create(:user, name: "Ben B") }
  let!(:owen) { create(:user, name: "Owen B") }

  before do
    create(:membership, user: alice, society: society_a, role: :member)
    create(:membership, user: olivia, society: society_a, role: :officer)
    create(:membership, user: ben, society: society_b, role: :member)
    create(:membership, user: owen, society: society_b, role: :officer)
  end

  let!(:claim_a) { create(:claim, society: society_a, claimant: alice, title: "Society A claim") }
  let!(:claim_b) { create(:claim, society: society_b, claimant: ben, title: "Society B claim") }

  it "hides another society's claim list from a member" do
    sign_in(alice)

    get society_claims_path(society_b)

    expect(response).to have_http_status(:not_found)
  end

  it "hides another society's claims from an officer" do
    sign_in(olivia)

    get society_claim_path(society_b, claim_b)

    expect(response).to have_http_status(:not_found)
  end

  it "never lists another society's claims" do
    sign_in(olivia)

    get society_claims_path(society_a)

    expect(response.body).to include("Society A claim")
    expect(response.body).not_to include("Society B claim")
  end

  it "refuses a cross-society approval" do
    sign_in(owen)

    post approve_society_claim_path(society_a, claim_a)

    expect(response).to have_http_status(:not_found)
    expect(claim_a.reload.status).to eq("submitted")
    expect(BudgetEntry.count).to eq(0)
  end

  it "refuses a cross-society rejection" do
    sign_in(olivia)

    post reject_society_claim_path(society_b, claim_b), params: { decision: { note: "Nope" } }

    expect(response).to have_http_status(:not_found)
    expect(claim_b.reload.status).to eq("submitted")
  end

  it "hides another society's budget" do
    sign_in(alice)

    get society_budget_path(society_b)

    expect(response).to have_http_status(:not_found)
  end

  it "hides another society's member roster" do
    sign_in(olivia)

    get society_members_path(society_b)

    expect(response).to have_http_status(:not_found)
  end

  it "keeps the budgets of two societies independent" do
    alice_claim = create(:claim, society: society_a, claimant: alice, amount_cents: 40_000)
    Claims::Approve.call(claim: alice_claim, reviewer: olivia)

    expect(society_a.reload.available_balance_cents).to eq(60_000)
    expect(society_b.reload.available_balance_cents).to eq(100_000)
  end

  it "keeps the same user's role per society independent" do
    create(:membership, user: alice, society: society_b, role: :officer)

    expect(alice.role_in(society_a)).to eq(:member)
    expect(alice.role_in(society_b)).to eq(:officer)
  end
end
