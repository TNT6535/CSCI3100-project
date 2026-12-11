require "rails_helper"

RSpec.describe "Members", type: :request do
  let(:people) { society_with_people }
  let(:society) { people[:society] }
  let(:officer) { people[:officer] }
  let(:member) { people[:member] }
  let(:other_member) { people[:other_member] }

  describe "GET /societies/:society_slug/members" do
    it "lets an officer see the roster and the add form" do
      sign_in(officer)

      get society_members_path(society)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(member.name)
      expect(response.body).to include(officer.name)
      expect(response.body).to include("OFFICER")
      expect(response.body).to include("MEMBER")
      expect(response.body).to include("Add member")
    end

    it "returns 403 to a member" do
      sign_in(member)

      get society_members_path(society)

      expect(response).to have_http_status(:forbidden)
      expect(response.body).to include("Only officers can view the member roster")
    end

    it "returns 404 for another society" do
      other_society = create(:society)
      sign_in(officer)

      get society_members_path(other_society)

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "POST /societies/:society_slug/members" do
    let(:outsider) { create(:user, name: "Carol Lee") }

    it "adds an existing user to the society" do
      sign_in(officer)

      expect do
        post society_members_path(society), params: { membership: { email: outsider.email, role: "member" } }
      end.to change(Membership, :count).by(1)

      membership = society.memberships.find_by!(user: outsider)
      expect(membership.role).to eq("member")
      expect(response).to redirect_to(society_members_path(society))
      follow_redirect!
      expect(response.body).to include("Carol Lee was added to the society")
    end

    it "adds the user with the requested role" do
      sign_in(officer)

      post society_members_path(society), params: { membership: { email: outsider.email, role: "officer" } }

      expect(society.memberships.find_by!(user: outsider).role).to eq("officer")
    end

    it "refuses an unknown email" do
      sign_in(officer)

      expect do
        post society_members_path(society), params: { membership: { email: "nobody@example.com", role: "member" } }
      end.not_to change(Membership, :count)

      follow_redirect!
      expect(response.body).to include("No user with that email")
    end

    it "refuses to add the same user twice" do
      sign_in(officer)

      expect do
        post society_members_path(society), params: { membership: { email: member.email, role: "officer" } }
      end.not_to change(Membership, :count)

      follow_redirect!
      expect(response.body).to include("already a member of this society")
    end

    it "refuses a member (BR-6)" do
      sign_in(member)

      expect do
        post society_members_path(society), params: { membership: { email: outsider.email, role: "member" } }
      end.not_to change(Membership, :count)

      expect(response).to have_http_status(:forbidden)
    end

    it "returns 404 to an officer of another society" do
      other_society = create(:society)
      other_officer = create(:user)
      create(:membership, user: other_officer, society: other_society, role: :officer)
      sign_in(other_officer)

      post society_members_path(society), params: { membership: { email: member.email, role: "member" } }

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "PATCH /societies/:society_slug/members/:id" do
    it "promotes a member to officer" do
      sign_in(officer)
      membership = society.memberships.find_by!(user: member)

      patch society_member_path(society, membership), params: { membership: { role: "officer" } }

      expect(membership.reload.role).to eq("officer")
      follow_redirect!
      expect(response.body).to include("is now an officer")
    end

    it "refuses to change your own role" do
      sign_in(officer)
      own_membership = society.memberships.find_by!(user: officer)

      patch society_member_path(society, own_membership), params: { membership: { role: "member" } }

      expect(own_membership.reload.role).to eq("officer")
      follow_redirect!
      expect(response.body).to include("You cannot change your own role")
    end

    it "returns 404 for a membership in another society" do
      other_society = create(:society)
      other_membership = create(:membership, society: other_society)
      sign_in(officer)

      patch society_member_path(society, other_membership), params: { membership: { role: "officer" } }

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "DELETE /societies/:society_slug/members/:id" do
    it "removes another member" do
      sign_in(officer)
      membership = society.memberships.find_by!(user: other_member)

      expect do
        delete society_member_path(society, membership)
      end.to change(Membership, :count).by(-1)

      follow_redirect!
      expect(response.body).to include("#{other_member.name} was removed from the society")
    end

    it "refuses to remove yourself" do
      sign_in(officer)
      own_membership = society.memberships.find_by!(user: officer)

      expect do
        delete society_member_path(society, own_membership)
      end.not_to change(Membership, :count)

      follow_redirect!
      expect(response.body).to include("You cannot remove yourself from the society")
    end

    it "keeps the claims of a removed member" do
      claim = create(:claim, society: society, claimant: member)
      sign_in(officer)
      membership = society.memberships.find_by!(user: member)

      delete society_member_path(society, membership)

      expect(claim.reload.claimant).to eq(member)
    end
  end
end
