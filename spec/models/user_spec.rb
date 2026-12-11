require "rails_helper"

RSpec.describe User do
  it "is valid with a name, email and password" do
    expect(build(:user)).to be_valid
  end

  it "normalises emails to lower case without surrounding spaces" do
    user = create(:user, email: "  Alice.Chan@Example.COM ")

    expect(user.email).to eq("alice.chan@example.com")
  end

  it "treats emails as case-insensitively unique" do
    create(:user, email: "alice@example.com")
    duplicate = build(:user, email: "ALICE@example.com")

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:email]).to include("has already been taken")
  end

  it "rejects malformed emails" do
    expect(build(:user, email: "not-an-email")).not_to be_valid
  end

  it "requires a password of at least 8 characters" do
    user = build(:user, password: "short", password_confirmation: "short")

    expect(user).not_to be_valid
    expect(user.errors[:password]).to be_present
  end

  it "authenticates with the password" do
    user = create(:user, password: "password123", password_confirmation: "password123")

    expect(user.authenticate("password123")).to eq(user)
    expect(user.authenticate("wrong-password")).to be(false)
  end

  it "reports the role held in a society" do
    society = create(:society)
    officer = create(:user)
    member = create(:user)
    outsider = create(:user)
    create(:membership, user: officer, society: society, role: :officer)
    create(:membership, user: member, society: society, role: :member)

    expect(officer.officer_of?(society)).to be(true)
    expect(officer.member_of?(society)).to be(true)
    expect(member.officer_of?(society)).to be(false)
    expect(member.member_of?(society)).to be(true)
    expect(outsider.member_of?(society)).to be(false)
    expect(member.role_in(society)).to eq(:member)
    expect(outsider.role_in(society)).to be_nil
    expect(member.role_in(nil)).to be_nil
  end
end
