require "rails_helper"

RSpec.describe Society do
  it "is valid with a name, slug and budget" do
    expect(build(:society)).to be_valid
  end

  it "derives a URL slug from the name when none is given" do
    society = Society.create!(name: "Computer Science Society", budget_cents: 0)

    expect(society.slug).to eq("computer-science-society")
    expect(society.to_param).to eq("computer-science-society")
  end

  it "requires a unique name" do
    create(:society, name: "Business Society")
    duplicate = build(:society, name: "Business Society")

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:name]).to include("has already been taken")
  end

  it "requires a non-negative integer budget" do
    expect(build(:society, budget_cents: -1)).not_to be_valid
    expect(build(:society, budget_cents: 1.5)).not_to be_valid
  end

  it "reports the role of each user" do
    society = create(:society)
    officer = create(:user)
    member = create(:user)
    outsider = create(:user)
    create(:membership, user: officer, society: society, role: :officer)
    create(:membership, user: member, society: society, role: :member)

    expect(society.officer?(officer)).to be(true)
    expect(society.officer?(member)).to be(false)
    expect(society.member?(member)).to be(true)
    expect(society.member?(outsider)).to be(false)
    expect(society.membership_for(outsider)).to be_nil
    expect(society.member?(nil)).to be(false)
  end

  it "calculates spent and available budget from the ledger" do
    society = create(:society, budget_cents: 100_000)
    claim = create(:claim, society: society, amount_cents: 30_000)
    create(:budget_entry, claim: claim, society: society, amount_cents: -30_000)

    expect(society.spent_cents).to eq(30_000)
    expect(society.available_balance_cents).to eq(70_000)
  end

  it "returns only the user's claims to members and every claim to officers" do
    society = create(:society)
    member = create(:user)
    officer = create(:user)
    create(:membership, user: member, society: society, role: :member)
    create(:membership, user: officer, society: society, role: :officer)
    own = create(:claim, society: society, claimant: member)
    create(:claim, society: society, claimant: officer)

    expect(society.claims_for(member)).to contain_exactly(own)
    expect(society.claims_for(officer).count).to eq(2)
    expect(society.claims_for(nil)).to be_empty
  end
end
