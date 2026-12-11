require "rails_helper"

RSpec.describe "Platform administration", type: :request do
  let!(:people) { society_with_people }
  let(:society) { people[:society] }
  let(:officer) { people[:officer] }
  let(:member) { people[:member] }

  let(:admin) { create(:user, name: "Ada Admin", platform_admin: true) }

  describe "access control" do
    it "redirects anonymous visitors to sign in" do
      get admin_root_path

      expect(response).to redirect_to(login_path)
    end

    it "returns 403 to a normal member" do
      sign_in(member)

      get admin_root_path

      expect(response).to have_http_status(:forbidden)
      expect(response.body).to include("Platform administrators only")
    end

    it "allows a platform administrator" do
      sign_in(admin)

      get admin_root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Platform administration")
      expect(response.body).to include(society.name)
    end

    it "blocks a member from posting to an admin endpoint" do
      sign_in(member)

      expect do
        post admin_societies_path, params: { society: { name: "Sneaky Society", budget: "100.00" } }
      end.not_to change(Society, :count)

      expect(response).to have_http_status(:forbidden)
    end
  end

  describe "POST /admin/societies" do
    it "creates a society from the dollar budget" do
      sign_in(admin)

      expect do
        post admin_societies_path, params: { society: { name: "Engineering Society", budget: "750.00" } }
      end.to change(Society, :count).by(1)

      created = Society.order(:id).last
      expect(created.slug).to eq("engineering-society")
      expect(created.budget_cents).to eq(75_000)
      follow_redirect!
      expect(response.body).to include("Engineering Society was created")
    end

    it "rejects invalid input" do
      sign_in(admin)

      expect do
        post admin_societies_path, params: { society: { name: "", budget: "abc" } }
      end.not_to change(Society, :count)

      expect(response).to have_http_status(422)
      expect(response.body).to include("Budget is not a number")
    end
  end

  describe "PATCH /admin/societies/:id" do
    it "raises the society budget" do
      sign_in(admin)

      patch admin_society_path(society), params: { society: { budget: "1,200.00" } }

      expect(society.reload.budget_cents).to eq(120_000)
      follow_redirect!
      expect(response.body).to include("was updated")
    end

    it "refuses to drop the budget below approved spending" do
      claim = create(:claim, :approved, society: society, claimant: member, amount_cents: 30_000)
      create(:budget_entry, claim: claim, society: society, approved_by: officer, amount_cents: -30_000)
      sign_in(admin)

      patch admin_society_path(society), params: { society: { budget: "200.00" } }

      expect(response).to have_http_status(422)
      expect(response.body).to include("Budget cannot be less than the amount already approved")
      expect(society.reload.budget_cents).to eq(100_000)
    end
  end

  describe "users" do
    it "creates a demo user account" do
      sign_in(admin)

      expect do
        post admin_users_path, params: {
          user: {
            name: "Dan Ho",
            email: "dan@example.com",
            password: "password123",
            password_confirmation: "password123"
          }
        }
      end.to change(User, :count).by(1)

      expect(User.find_by(email: "dan@example.com")).to be_present
      follow_redirect!
      expect(response.body).to include("Dan Ho was created")
    end

    it "renders validation errors for an invalid account" do
      sign_in(admin)

      expect do
        post admin_users_path, params: {
          user: { name: "Bad", email: "bad@example.com", password: "short", password_confirmation: "short" }
        }
      end.not_to change(User, :count)

      expect(response).to have_http_status(422)
    end

    it "grants platform administrator access" do
      sign_in(admin)

      patch admin_user_path(member), params: { user: { platform_admin: "1" } }

      expect(member.reload.platform_admin?).to be(true)
    end

    it "refuses to remove your own administrator access" do
      sign_in(admin)

      patch admin_user_path(admin), params: { user: { platform_admin: "0" } }

      expect(admin.reload.platform_admin?).to be(true)
      follow_redirect!
      expect(response.body).to include("You cannot remove your own administrator access")
    end
  end

  describe "memberships" do
    let(:outsider) { create(:user, name: "Carol Lee") }

    it "adds a user to a society as an officer" do
      sign_in(admin)

      expect do
        post admin_memberships_path, params: {
          membership: { email: outsider.email, society_id: society.id, role: "officer" }
        }
      end.to change(Membership, :count).by(1)

      expect(society.memberships.find_by!(user: outsider).role).to eq("officer")
    end

    it "removes a membership" do
      membership = society.memberships.find_by!(user: people[:other_member])
      sign_in(admin)

      expect do
        delete admin_membership_path(membership)
      end.to change(Membership, :count).by(-1)

      follow_redirect!
      expect(response.body).to include("was removed from")
    end

    it "refuses to remove the last officer" do
      membership = society.memberships.find_by!(user: officer)
      sign_in(admin)

      expect do
        delete admin_membership_path(membership)
      end.not_to change(Membership, :count)

      follow_redirect!
      expect(response.body).to include("The society needs at least one officer")
    end

    it "refuses to remove your own membership" do
      create(:membership, user: admin, society: society, role: :member)
      membership = society.memberships.find_by!(user: admin)
      sign_in(admin)

      expect do
        delete admin_membership_path(membership)
      end.not_to change(Membership, :count)

      follow_redirect!
      expect(response.body).to include("You cannot remove your own membership")
    end

    it "reports an unknown email" do
      sign_in(admin)

      expect do
        post admin_memberships_path, params: {
          membership: { email: "nobody@example.com", society_id: society.id, role: "member" }
        }
      end.not_to change(Membership, :count)

      follow_redirect!
      expect(response.body).to include("No user with that email")
    end
  end
end
