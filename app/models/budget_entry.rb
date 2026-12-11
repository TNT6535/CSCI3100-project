# An immutable ledger row recording that one approved claim consumed part of a
# society's simulated budget. Amounts are negative debits, e.g. -25000 for
# HK$250.00. The unique index on claim_id guarantees a claim is charged once.
class BudgetEntry < ApplicationRecord
  belongs_to :society
  belongs_to :claim
  belongs_to :approved_by, class_name: "User", inverse_of: :authorised_budget_entries

  validates :amount_cents, numericality: { only_integer: true, less_than: 0 }
  validates :approved_at, presence: true
  validates :claim_id, uniqueness: { message: "already has a budget entry" }

  # The ledger row must belong to the same society as the claim it settles.
  validate :society_matches_claim

  private

  def society_matches_claim
    return if claim.blank? || society.blank?
    return if claim.society_id == society_id

    errors.add(:society, "must match the claim's society")
  end
end
