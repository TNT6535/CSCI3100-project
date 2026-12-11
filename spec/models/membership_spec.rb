require "rails_helper"

RSpec.describe Membership do
  it "defaults to the member role" do
    membership = create(:membership)

    expect(membership.role).to eq("member")
    expect(membership).to be_member
    expect(membership).not_to be_officer
  end

  it "supports the officer role" do
    membership = create(:membership, role: :officer)

    expect(membership).to be_officer
  end

  it "rejects unknown roles" do
    membership = build(:membership, role: :treasurer)

    expect(membership).not_to be_valid
  end

  it "allows a user only one membership per society" do
    existing = create(:membership)
    duplicate = build(:membership, user: existing.user, society: existing.society, role: :officer)

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:user_id]).to include("already has a role in this society")
  end

  it "allows the same user to join different societies" do
    other = build(:membership, user: create(:membership).user)

    expect(other).to be_valid
  end
end
