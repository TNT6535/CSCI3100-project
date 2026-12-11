# A person using the service. Global identity only: the role (member/officer)
# is stored per society on Membership, so the same user can have different
# roles in different societies.
class User < ApplicationRecord
  has_secure_password

  has_many :memberships, dependent: :destroy
  has_many :societies, through: :memberships

  # Claims this user submitted.
  has_many :claims, foreign_key: :claimant_id, inverse_of: :claimant, dependent: :destroy
  # Claims this user reviewed.
  has_many :reviewed_claims, foreign_key: :reviewer_id, class_name: "Claim",
                             inverse_of: :reviewer, dependent: :nullify
  # Ledger rows this user authorised.
  has_many :authorised_budget_entries, foreign_key: :approved_by_id,
                                       class_name: "BudgetEntry",
                                       inverse_of: :approved_by, dependent: :restrict_with_error

  # Emails are stored in lower case so that uniqueness is case-insensitive.
  normalizes :email, with: ->(email) { email.to_s.strip.downcase }

  validates :name, presence: true, length: { maximum: 100 }
  validates :email, presence: true,
                    uniqueness: { case_sensitive: false },
                    format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :password, length: { minimum: 8 }, allow_nil: true

  # True when the user is an officer of the given society.
  def officer_of?(society)
    return false if society.nil?

    memberships.exists?(society_id: society.id, role: :officer)
  end

  # True when the user belongs to the given society with any role.
  def member_of?(society)
    return false if society.nil?

    memberships.exists?(society_id: society.id)
  end

  # The role symbol (:member or :officer) in the given society, or nil.
  def role_in(society)
    return nil if society.nil?

    memberships.find_by(society_id: society.id)&.role&.to_sym
  end
end
