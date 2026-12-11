# Helpers for request specs: signing in through the real login endpoint keeps
# the session cookie handling identical to the browser workflow.
module RequestAuthHelpers
  DEFAULT_PASSWORD = "password123"

  def sign_in(user, password: DEFAULT_PASSWORD)
    post login_path, params: { email: user.email, password: password }
  end

  def sign_out
    delete logout_path
  end

  # Creates a society with two members (one officer) and returns the fixtures.
  def society_with_people(society: nil, budget_cents: 100_000)
    society ||= create(:society, budget_cents: budget_cents)
    officer = create(:user, name: "Officer #{society.id}")
    member = create(:user, name: "Member #{society.id}")
    other_member = create(:user, name: "Other Member #{society.id}")

    create(:membership, user: officer, society: society, role: :officer)
    create(:membership, user: member, society: society, role: :member)
    create(:membership, user: other_member, society: society, role: :member)

    { society: society, officer: officer, member: member, other_member: other_member }
  end
end

RSpec.configure do |config|
  config.include RequestAuthHelpers, type: :request
end
