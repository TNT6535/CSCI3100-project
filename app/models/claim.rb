# An expense claim submitted by a member of a society.
#
# Status machine:
#   submitted --approve--> approved   (terminal)
#   submitted --reject --> rejected
#   revised   --approve--> approved   (terminal)
#   revised   --reject --> rejected
#   rejected  --revise --> a NEW claim row with status "revised"
#
# Approved claims are immutable and may consume the budget exactly once.
class Claim < ApplicationRecord
  # Category codes stored in the database.
  CATEGORIES = {
    transportation: 0,
    meals: 1,
    supplies: 2,
    equipment: 3,
    other: 4
  }.freeze

  # Status codes stored in the database.
  STATUSES = {
    submitted: 0,
    approved: 1,
    rejected: 2,
    revised: 3
  }.freeze

  # A single claim may not exceed HK$10,000.00 (fictional amounts only).
  MAX_AMOUNT_CENTS = 1_000_000

  # The form edits a virtual "amount" in dollars, so validation messages should
  # say "Amount" rather than the underlying "Amount cents".
  def self.human_attribute_name(attribute, options = {})
    return "Amount" if attribute.to_s == "amount_cents"

    super
  end

  belongs_to :society
  belongs_to :claimant, class_name: "User", inverse_of: :claims
  belongs_to :reviewer, class_name: "User", optional: true, inverse_of: :reviewed_claims
  belongs_to :previous_claim, class_name: "Claim", optional: true, inverse_of: :revisions

  has_many :revisions, class_name: "Claim", foreign_key: :previous_claim_id,
                       inverse_of: :previous_claim, dependent: :nullify
  has_one :budget_entry, dependent: :restrict_with_error

  enum :category, CATEGORIES, default: :other, validate: true
  enum :status, STATUSES, default: :submitted, validate: true

  # Store the value typed into the amount field so the form can be re-rendered
  # with the user's input when validation fails.
  attr_reader :amount_input

  validates :title, presence: true, length: { minimum: 3, maximum: 120 }
  validates :description, length: { maximum: 2_000 }, allow_blank: true
  validates :amount_cents, numericality: {
    only_integer: true,
    greater_than: 0,
    less_than_or_equal_to: MAX_AMOUNT_CENTS
  }
  validates :spent_on, presence: true
  validates :receipt_reference, presence: true, length: { maximum: 120 }
  validates :revision_number, numericality: { only_integer: true, greater_than_or_equal_to: 1 }
  validates :previous_claim_id, uniqueness: true, allow_nil: true

  validate :spent_on_cannot_be_in_the_future
  validate :decision_note_required_when_rejected
  validate :society_and_claimant_are_immutable, on: :update
  validate :approved_claims_are_immutable, on: :update
  validate :claimant_must_belong_to_the_society, on: :create

  # Most recent first, used by every list view.
  scope :newest_first, -> { order(created_at: :desc, id: :desc) }
  scope :awaiting_review, -> { where(status: %i[submitted revised]) }

  # Search and filter scope used by the claims list (BR: useful search).
  # Every filter is optional and filters combine with AND.
  scope :filtered, lambda { |filters|
    filters = (filters || {}).to_h.symbolize_keys
    result = all

    if filters[:q].present?
      pattern = "%#{Claim.sanitize_sql_like(filters[:q].to_s.strip)}%"
      result = result.where("claims.title LIKE :pattern OR claims.description LIKE :pattern", pattern: pattern)
    end

    if filters[:status].present? && Claim.statuses.key?(filters[:status].to_s)
      result = result.where(status: filters[:status].to_s)
    end

    if filters[:category].present? && Claim.categories.key?(filters[:category].to_s)
      result = result.where(category: filters[:category].to_s)
    end

    if filters[:claimant].present?
      pattern = "%#{Claim.sanitize_sql_like(filters[:claimant].to_s.strip)}%"
      result = result.joins(:claimant).where("users.name LIKE ?", pattern)
    end

    if (minimum = Money.to_cents(filters[:min_amount]))
      result = result.where("claims.amount_cents >= ?", minimum)
    end
    if (maximum = Money.to_cents(filters[:max_amount]))
      result = result.where("claims.amount_cents <= ?", maximum)
    end
    if (from = Claim.parse_date(filters[:from]))
      result = result.where("claims.spent_on >= ?", from)
    end
    if (to = Claim.parse_date(filters[:to]))
      result = result.where("claims.spent_on <= ?", to)
    end

    result
  }

  # Parses a date from filter params, returning nil for blank/invalid input.
  def self.parse_date(value)
    return nil if value.blank?

    Date.parse(value.to_s)
  rescue ArgumentError, TypeError
    nil
  end

  # Virtual attribute so forms can accept a dollar amount such as "250.00".
  def amount
    return @amount_input if defined?(@amount_input) && !@amount_input.nil?
    return nil if amount_cents.nil?

    Kernel.format("%.2f", amount_cents / 100.0)
  end

  def amount=(value)
    @amount_input = value
    self.amount_cents = Money.to_cents(value)
  end

  # True while the claim is waiting for an officer decision.
  def awaiting_review?
    submitted? || revised?
  end

  # BR-5 / BR-6: only the claimant may edit, and only while submitted.
  def editable_by?(user)
    claimant_id == user&.id && submitted?
  end

  # BR-7: only the claimant may revise, only a rejected claim, and only once.
  def revisable_by?(user)
    claimant_id == user&.id && rejected? && !already_revised?
  end

  # True when a later revision already replaced this claim.
  def already_revised?
    return false unless persisted?

    self.class.exists?(previous_claim_id: id)
  end

  # BR-2: an officer may review a pending claim, but never their own.
  def reviewable_by?(user)
    return false if user.nil?
    return false if claimant_id == user.id

    awaiting_review? && society.officer?(user)
  end

  # The claim this revision replaces, if any.
  def revision?
    previous_claim_id.present?
  end

  private

  # BR-8: expenses must not be dated in the future.
  def spent_on_cannot_be_in_the_future
    return if spent_on.blank? || spent_on <= Date.current

    errors.add(:spent_on, "can't be in the future")
  end

  # A rejected claim must explain the decision to its claimant.
  def decision_note_required_when_rejected
    return unless rejected? && decision_note.blank?

    errors.add(:base, "A rejection needs a decision note")
  end

  # Ownership must never be transferred between societies or users.
  def society_and_claimant_are_immutable
    errors.add(:society_id, "cannot be changed") if society_id_changed?
    errors.add(:claimant_id, "cannot be changed") if claimant_id_changed?
  end

  # BR-5 at the model layer: once a claim is approved, no attribute may change.
  # The approval itself is a transition from a non-approved status, so it is
  # allowed; a later edit is not.
  def approved_claims_are_immutable
    return unless status_in_database == "approved"
    return unless changed?

    errors.add(:base, "Approved claims cannot be edited.")
  end

  # A claim may only be submitted on behalf of a member of that society.
  def claimant_must_belong_to_the_society
    return if society.blank? || claimant.blank?
    return if society.member?(claimant)

    errors.add(:claimant, "must be a member of the society")
  end
end
