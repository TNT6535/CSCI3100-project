# A society (the tenant / organization) owns its memberships, claims and the
# simulated budget ledger. Every other record is scoped to exactly one society.
class Society < ApplicationRecord
  has_many :memberships, dependent: :destroy
  has_many :users, through: :memberships
  has_many :claims, dependent: :destroy
  has_many :budget_entries, dependent: :destroy

  before_validation :assign_slug

  # The slug is used in URLs, e.g. /societies/cs-society/claims.
  SLUG_FORMAT = /\A[a-z0-9]+(?:-[a-z0-9]+)*\z/

  validates :name, presence: true, uniqueness: true, length: { maximum: 120 }
  validates :slug, presence: true, uniqueness: true, format: { with: SLUG_FORMAT }
  validates :budget_cents, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  # Uses the slug instead of the numeric id in URL helpers.
  def to_param
    slug
  end

  # Returns the membership of +user+ in this society, or nil.
  def membership_for(user)
    return nil if user.nil?

    memberships.find_by(user_id: user.id)
  end

  # True when +user+ has the officer role in this society.
  def officer?(user)
    membership_for(user)&.officer? || false
  end

  # True when +user+ has any membership (member or officer) in this society.
  def member?(user)
    membership_for(user).present?
  end

  # Claims the given user is allowed to read: officers see every claim in the
  # society, members see only their own (BR-6).
  def claims_for(user)
    return claims.none if user.nil?
    return claims if officer?(user)

    claims.where(claimant_id: user.id)
  end

  # Total amount already approved against the budget (positive cents).
  def spent_cents
    -budget_entries.sum(:amount_cents)
  end

  # BR-4: money still available to approve. Ledger entries are negative, so
  # adding them to the allocation subtracts the approved claims.
  def available_balance_cents
    budget_cents + budget_entries.sum(:amount_cents)
  end

  private

  # Derives a URL-safe slug from the name when one was not supplied.
  def assign_slug
    self.slug = name.to_s.parameterize if slug.blank?
  end
end
