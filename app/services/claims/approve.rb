module Claims
  # Approves a claim: writes exactly one negative budget ledger entry and marks
  # the claim approved, atomically.
  #
  # Business rules enforced here:
  #   BR-2 claimant cannot approve their own claim
  #   BR-3 the budget is updated at most once per claim
  #   BR-4 the approval may not exceed the society's available balance
  #   BR-6 only an officer of the claim's society may approve
  class Approve
    def self.call(claim:, reviewer:, decision_note: nil)
      new(claim: claim, reviewer: reviewer, decision_note: decision_note).call
    end

    def initialize(claim:, reviewer:, decision_note: nil)
      @claim = claim
      @reviewer = reviewer
      @decision_note = decision_note.presence
    end

    # Returns the new BudgetEntry.
    def call
      society = @claim.society

      # Lock the society row so two concurrent approvals cannot both spend the
      # last of the available balance.
      society.with_lock do
        @claim.reload
        ensure_officer!
        ensure_not_self_review!
        ensure_pending!
        ensure_sufficient_budget!(society)

        entry = @claim.create_budget_entry!(
          society: society,
          amount_cents: -@claim.amount_cents,
          approved_by: @reviewer,
          approved_at: Time.current,
          memo: "Approved claim ##{@claim.id}: #{@claim.title}"
        )

        @claim.update!(
          status: :approved,
          reviewer: @reviewer,
          reviewed_at: Time.current,
          decision_note: @decision_note
        )

        entry
      end
    rescue ActiveRecord::RecordNotUnique
      # The unique index on budget_entries.claim_id is the last line of defence
      # for BR-3, e.g. under two simultaneous approval requests.
      raise AlreadyReviewed, "This claim has already been reviewed."
    end

    private

    def ensure_officer!
      return if @claim.society.officer?(@reviewer)

      raise NotAuthorized, "Only officers can review claims."
    end

    def ensure_not_self_review!
      return unless @claim.claimant_id == @reviewer&.id

      raise SelfReview, "You cannot approve or reject your own claim."
    end

    def ensure_pending!
      return if @claim.awaiting_review?

      raise AlreadyReviewed, "This claim has already been reviewed."
    end

    def ensure_sufficient_budget!(society)
      return if @claim.amount_cents <= society.available_balance_cents

      raise InsufficientBudget, "The claim amount exceeds the available balance."
    end
  end
end
