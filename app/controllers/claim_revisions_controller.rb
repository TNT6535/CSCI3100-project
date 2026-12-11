# Revising a rejected claim. GET renders the prefilled revision form; POST
# creates a brand new claim row with status "revised" (BR-7).
class ClaimRevisionsController < ApplicationController
  before_action :set_society
  before_action :set_claim

  # GET /societies/:society_slug/claims/:id/revise
  def new
    return if redirect_unless_revisable!

    @revision = build_prefilled_claim
  end

  # POST /societies/:society_slug/claims/:id/revise
  def create
    return if redirect_unless_revisable!

    revised = Claims::Revise.call(claim: @claim, actor: current_user, attributes: revision_params)
    redirect_to society_claim_path(@society, revised), notice: "Claim revised and resubmitted."
  rescue Claims::NotAuthorized => e
    render_forbidden(e.message)
  rescue Claims::Error => e
    redirect_to society_claim_path(@society, @claim), alert: e.message
  rescue ActiveRecord::RecordInvalid => e
    # Invalid revision input: show the form again with the validation messages.
    @revision = e.record
    render :new, status: 422
  end

  private

  def set_claim
    @claim = @society.claims_for(current_user).find(params[:id])
  end

  # Returns true when the request was halted with a redirect explaining why.
  def redirect_unless_revisable!
    return false if @claim.revisable_by?(current_user)

    alert =
      if @claim.claimant_id != current_user.id
        "Only the claimant can revise this claim."
      elsif @claim.approved?
        "Approved claims cannot be revised."
      elsif @claim.rejected?
        "This claim has already been revised."
      else
        "Only a rejected claim can be revised."
      end

    redirect_to society_claim_path(@society, @claim), alert: alert
    true
  end

  # A fresh, unsaved claim carrying the rejected claim's current values so the
  # form starts from the previous submission.
  def build_prefilled_claim
    Claim.new(
      title: @claim.title,
      description: @claim.description,
      category: @claim.category,
      amount_cents: @claim.amount_cents,
      spent_on: @claim.spent_on,
      receipt_reference: @claim.receipt_reference
    )
  end

  def revision_params
    params.require(:claim).permit(:title, :description, :category, :amount, :spent_on, :receipt_reference)
  end
end
