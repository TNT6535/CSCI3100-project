# Helpers shared by every Cucumber step. They create records directly through
# the application's own models and services so that the scenarios only have to
# describe the user-visible workflow.
module AcceptanceHelpers
  DEFAULT_PASSWORD = "password123"

  # Creates a society with a budget expressed in dollars, e.g. "1,000.00".
  def create_society(name, budget)
    Society.find_by(name: name) || Society.create!(
      name: name,
      budget_cents: Money.to_cents(budget),
      description: "#{name} (demo society)"
    )
  end

  def society_named(name)
    Society.find_by!(name: name)
  end

  # Creates a person and optionally their membership in a society.
  def create_person(name:, email:, society: nil, role: nil, platform_admin: false)
    user = User.find_or_initialize_by(email: email)
    user.name = name
    user.password = DEFAULT_PASSWORD
    user.password_confirmation = DEFAULT_PASSWORD
    user.platform_admin = platform_admin
    user.save!

    if society && role
      Membership.find_or_create_by!(user: user, society: society) do |membership|
        membership.role = role
      end
    end

    user
  end

  # The membership of the person with this email in the named society, or nil.
  def membership_for(email, society_name)
    society = Society.find_by(name: society_name)
    return nil if society.nil?

    society.memberships.includes(:user).find { |membership| membership.user.email == email.to_s.downcase }
  end

  # Creates a claim on behalf of the given user in the user's first society.
  def create_claim(title:, amount:, email:, category: :transportation, status: :submitted)
    claimant = User.find_by!(email: email)
    society = claimant.societies.first
    raise "User #{email} does not belong to any society" if society.nil?

    Claim.create!(
      society: society,
      claimant: claimant,
      title: title,
      category: category,
      amount_cents: Money.to_cents(amount),
      spent_on: Date.current,
      receipt_reference: "receipt-#{SecureRandom.hex(2)}.pdf",
      status: status
    )
  end

  # Returns an officer of the society who is not the excluded user, creating a
  # backup officer when the scenario did not provide one.
  def officer_for(society, exclude: nil)
    membership = society.memberships.officer
                        .where.not(user_id: exclude&.id)
                        .includes(:user)
                        .first
    return membership.user if membership

    create_person(
      name: "Backup Officer",
      email: "officer-#{society.slug}-#{SecureRandom.hex(2)}@example.com",
      society: society,
      role: :officer
    )
  end

  # The most recent claim with this title (highest revision number wins).
  def latest_claim(title)
    Claim.where(title: title).order(revision_number: :desc, id: :desc).first ||
      raise("No claim titled #{title.inspect}")
  end

  # The first claim with this title (revision number 1).
  def original_claim(title)
    Claim.where(title: title).order(:revision_number, :id).first ||
      raise("No claim titled #{title.inspect}")
  end

  # The newest rejected claim that has not been revised yet — the only claim a
  # claimant is actually allowed to revise.
  def revisable_claim(title)
    Claim.where(title: title, status: :rejected)
         .order(revision_number: :desc, id: :desc)
         .detect { |claim| !claim.already_revised? } ||
      raise("No revisable claim titled #{title.inspect}")
  end

  # The society of the currently signed-in user (scenarios use one society per user).
  def current_society
    @current_user&.societies&.first || raise("No signed-in user in this scenario")
  end

  # Fills the claim form. Values are supplied as a Gherkin table.
  def fill_claim_form(table, exclude: [])
    rows = table.rows_hash

    fill_in "Title", with: rows["title"].to_s if rows.key?("title") && !exclude.include?("title")
    fill_in "Description", with: rows["description"].to_s if rows.key?("description")
    select rows["category"].to_s, from: "Category" if rows.key?("category")
    fill_in "Amount", with: rows["amount"].to_s if rows.key?("amount")
    fill_in "Receipt reference", with: rows["receipt"].to_s if rows.key?("receipt")

    return if exclude.include?("spent_on") || !rows.key?("spent_on")

    fill_in "Date spent", with: relative_date(rows["spent_on"].to_s)
  end

  # Converts "tomorrow"/"yesterday" or an ISO date into a form value.
  def relative_date(value)
    date =
      case value
      when "today" then Date.current
      when "tomorrow" then Date.current + 1
      when "yesterday" then Date.current - 1
      else Date.parse(value)
      end

    date.strftime("%Y-%m-%d")
  end
end

World(AcceptanceHelpers)
