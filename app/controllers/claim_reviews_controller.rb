# Approve / reject endpoints. They are separate from ClaimsController so that
# the review rules (BR-2, BR-3, BR-4, BR-6) live behind a single guarded entry
# point, reachable only through POST.
class ClaimReviewsController < ApplicationController
  before_action :set_society
  before_action :set_claim

  # POST /societies/:society_slug/claims/:id/approve
  def approve
    Claims::Approve.call(claim: @claim, reviewer: current_user, decision_note: decision_note)
    redirect_to society_claim_path(@society, @claim), notice: "Claim approved."
  rescue Claims::NotAuthorized => e
    # The user is signed in but is not an officer: 403.
    render_forbidden(e.message)
  rescue Claims::Error => e
    # Business-rule failure (self review, overspend, already reviewed): no
    # state changed, so send the user back with an explanation.
    redirect_to society_claim_path(@society, @claim), alert: e.message
  end

  # POST /societies/:society_slug/claims/:id/reject
  def reject
    Claims::Reject.call(claim: @claim, reviewer: current_user, decision_note: decision_note)
    redirect_to society_claim_path(@society, @claim), notice: "Claim rejected."
  rescue Claims::NotAuthorized => e
    render_forbidden(e.message)
  rescue Claims::Error => e
    redirect_to society_claim_path(@society, @claim), alert: e.message
  end

  private

  # Members only ever reach their own claims through this scope; reviewing a
  # foreign claim is stopped here as 404, or by the service as 403.
  def set_claim
    @claim = @society.claims_for(current_user).find(params[:id])
  end

  # The optional note comes from the review form's "decision" field group.
  def decision_note
    params.dig(:decision, :note)
  end
end
