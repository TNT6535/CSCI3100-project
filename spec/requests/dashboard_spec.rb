require "rails_helper"

RSpec.describe "Dashboard", type: :request do
  let(:people) { society_with_people }
  let(:society) { people[:society] }
  let(:officer) { people[:officer] }
  let(:member) { people[:member] }

  describe "GET /" do
    it "redirects visitors who are not signed in" do
      get root_path

      expect(response).to redirect_to(login_path)
    end

    it "lists the societies of the signed-in member with their budget" do
      create(:claim, society: society, claimant: member)
      sign_in(member)

      get root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(society.name)
      expect(response.body).to include("$1,000.00")
      expect(response.body).to include("MEMBER")
      expect(response.body).not_to include("Awaiting review")
    end

    it "shows officers their pending review count" do
      create(:claim, society: society, claimant: member)
      create(:claim, society: society, claimant: member)
      sign_in(officer)

      get root_path

      expect(response.body).to include("Awaiting review")
      expect(response.body).to include("OFFICER")
    end

    it "does not list societies the user does not belong to" do
      other_society = create(:society, name: "Business Society")
      sign_in(member)

      get root_path

      expect(response.body).not_to include(other_society.name)
    end

    it "tells a user without memberships that they have none" do
      sign_in(create(:user))

      get root_path

      expect(response.body).to include("You are not a member of any society yet")
    end
  end
end
