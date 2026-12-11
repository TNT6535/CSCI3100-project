module Claims
  # Rejects a pending claim. No budget is consumed; the decision and its note
  # are recorded so the claimant knows what to fix before revising.
  #
  # Business rules enforced here:
  #   BR-2 claimant cannot reject their own claim
  #   BR-6 only an officer of the claim's society may reject
  class Reject
    def self.call(claim:, reviewer:, decision_note:)
      new(claim: claim, reviewer: reviewer, decision_note: decision_note).call
    end

    def initialize(claim:, reviewer:, decision_note:)
      @claim = claim
      @reviewer = reviewer
      @decision_note = decision_note.to_s.strip
    end

    # Returns the updated claim.
    def call
      @claim.with_lock do
        @claim.reload
        ensure_officer!
        ensure_not_self_review!
        ensure_pending!
        ensure_note!

        @claim.update!(
          status: :rejected,
          reviewer: @reviewer,
          reviewed_at: Time.current,
          decision_note: @decision_note
        )
      end

      @claim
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

    def ensure_note!
      return if @decision_note.present?

      raise InvalidTransition, "A rejection needs a decision note."
    end
  end
end
