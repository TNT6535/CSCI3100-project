# Claim submission, reading, editing and the filtered list. All lookups are
# scoped to the society in the URL and to what the current user may see, so a
# guessed URL from another society or another member returns 404 (BR-1, BR-6).
class ClaimsController < ApplicationController
  before_action :set_society
  before_action :set_claim, only: %i[show edit update]

  # GET /societies/:society_slug/claims
  def index
    @filters = filter_params.to_h.symbolize_keys
    @claims = @society.claims_for(current_user)
                      .filtered(@filters)
                      .includes(:claimant, :reviewer)
                      .newest_first
  end

  # GET /societies/:society_slug/claims/:id
  def show; end

  # GET /societies/:society_slug/claims/new
  def new
    @claim = @society.claims.new(claimant: current_user, spent_on: Date.current)
  end

  # POST /societies/:society_slug/claims
  def create
    @claim = @society.claims.new(claim_params.merge(claimant: current_user, status: :submitted))

    if @claim.save
      redirect_to society_claim_path(@society, @claim), notice: "Claim submitted."
    else
      # Re-render the form with the user's input and validation messages.
      render :new, status: 422
    end
  end

  # GET /societies/:society_slug/claims/:id/edit
  def edit
    redirect_back_to_claim_unless_editable
  end

  # PATCH/PUT /societies/:society_slug/claims/:id
  def update
    return if redirect_back_to_claim_unless_editable

    if @claim.update(claim_params)
      redirect_to society_claim_path(@society, @claim), notice: "Claim updated."
    else
      render :edit, status: 422
    end
  end

  private

  def set_claim
    # Members can only find their own claims; officers can find all claims of
    # the society. Anything else raises RecordNotFound => 404.
    @claim = @society.claims_for(current_user).find(params[:id])
  end

  # BR-5: an approved claim can never be edited. Only the claimant may edit a
  # claim, and only while it is still submitted.
  #
  # Returns true when the request was halted with a redirect.
  def redirect_back_to_claim_unless_editable
    return false if @claim.editable_by?(current_user)

    alert =
      if @claim.approved?
        "Approved claims cannot be edited."
      else
        "Only the claimant can edit a submitted claim."
      end

    redirect_to society_claim_path(@society, @claim), alert: alert
    true
  end

  def claim_params
    params.require(:claim).permit(:title, :description, :category, :amount, :spent_on, :receipt_reference)
  end

  def filter_params
    params.permit(:q, :status, :category, :claimant, :min_amount, :max_amount, :from, :to)
  end
end
