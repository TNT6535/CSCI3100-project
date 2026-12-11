require "rails_helper"

RSpec.describe "Authentication", type: :request do
  let(:society) { create(:society) }
  let(:user) { create(:user, name: "Alice Chan", email: "alice@example.com") }

  before { create(:membership, user: user, society: society) }

  describe "GET /login" do
    it "renders the sign-in form" do
      get login_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Sign in")
    end

    it "redirects an already signed-in user to the dashboard" do
      sign_in(user)

      get login_path

      expect(response).to redirect_to(root_path)
    end
  end

  describe "POST /login" do
    it "signs the user in with valid credentials" do
      post login_path, params: { email: user.email, password: "password123" }

      expect(response).to redirect_to(root_path)
      follow_redirect!
      expect(response.body).to include("Signed in as Alice Chan")
    end

    it "accepts the email in any case and with surrounding spaces" do
      post login_path, params: { email: "  ALICE@Example.com ", password: "password123" }

      expect(response).to redirect_to(root_path)
    end

    it "rejects a wrong password" do
      post login_path, params: { email: user.email, password: "wrong-password" }

      expect(response).to have_http_status(422)
      expect(response.body).to include("Invalid email or password")
    end

    it "rejects an unknown email without revealing it" do
      post login_path, params: { email: "nobody@example.com", password: "password123" }

      expect(response).to have_http_status(422)
      expect(response.body).to include("Invalid email or password")
    end
  end

  describe "DELETE /logout" do
    it "ends the session" do
      sign_in(user)

      delete logout_path

      expect(response).to redirect_to(login_path)
      follow_redirect!
      expect(response.body).to include("Signed out.")
    end
  end

  describe "access without a session" do
    it "redirects to the sign-in page with a message" do
      get society_claims_path(society)

      expect(response).to redirect_to(login_path)
      follow_redirect!
      expect(response.body).to include("Please sign in to continue")
    end

    it "protects the dashboard" do
      get root_path

      expect(response).to redirect_to(login_path)
    end

    it "does not expose a claim through a direct URL" do
      claim = create(:claim, society: society, claimant: user)

      get society_claim_path(society, claim)

      expect(response).to redirect_to(login_path)
    end
  end
end
