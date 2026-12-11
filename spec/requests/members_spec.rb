require "rails_helper"

RSpec.describe "Members", type: :request do
  let(:people) { society_with_people }
  let(:society) { people[:society] }
  let(:officer) { people[:officer] }
  let(:member) { people[:member] }

  describe "GET /societies/:society_slug/members" do
    it "lets an officer see the roster" do
      sign_in(officer)

      get society_members_path(society)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(member.name)
      expect(response.body).to include(officer.name)
      expect(response.body).to include("OFFICER")
      expect(response.body).to include("MEMBER")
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
end
