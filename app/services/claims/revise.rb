module Claims
  # Revises a rejected claim by creating a NEW claim row with status "revised",
  # linked to the rejected one through previous_claim_id. The rejected row is
  # kept untouched for history (BR-7).
  #
  # Business rules enforced here:
  #   BR-5 approved claims cannot be revised
  #   BR-6 only the claimant may revise
  #   BR-7 a rejected claim may be revised exactly once
  class Revise
    def self.call(claim:, actor:, attributes: {})
      new(claim: claim, actor: actor, attributes: attributes).call
    end

    def initialize(claim:, actor:, attributes: {})
      @claim = claim
      @actor = actor
      @attributes = (attributes || {}).to_h.symbolize_keys
    end

    # Returns the new revised Claim.
    def call
      raise NotAuthorized, "Only the claimant can revise this claim." unless @claim.claimant_id == @actor&.id
      raise InvalidTransition, "Only a rejected claim can be revised." unless @claim.rejected?

      @claim.with_lock do
        @claim.reload
        raise InvalidTransition, "Only a rejected claim can be revised." unless @claim.rejected?
        raise InvalidTransition, "This claim has already been revised." if already_revised?

        new_claim = build_revision
        new_claim.save!
        new_claim
      end
    end

    private

    def already_revised?
      Claim.exists?(previous_claim_id: @claim.id)
    end

    # Builds the replacement claim, copying any field the form did not change.
    def build_revision
      revision = Claim.new(
        society: @claim.society,
        claimant: @claim.claimant,
        title: @attributes[:title].presence || @claim.title,
        description: @attributes[:description].presence || @claim.description,
        category: @attributes[:category].presence || @claim.category,
        spent_on: @attributes[:spent_on].presence || @claim.spent_on,
        receipt_reference: @attributes[:receipt_reference].presence || @claim.receipt_reference,
        status: :revised,
        previous_claim: @claim,
        revision_number: @claim.revision_number + 1
      )

      if @attributes[:amount].present?
        revision.amount = @attributes[:amount]
      else
        revision.amount_cents = @claim.amount_cents
      end

      revision
    end
  end
end
