# Officer-only member roster for one society.
#
# All actions require the current user to be an officer of the society in the
# URL. Memberships are never deleted by the claimant-facing workflow, so the
# claimant keeps the historical claims they already submitted.
class MembersController < ApplicationController
  before_action :set_society
  before_action :require_officer!
  before_action :set_membership, only: %i[update destroy]

  # GET /societies/:society_slug/members
  def index
    @memberships = @society.memberships.includes(:user).sort_by do |membership|
      [membership.officer? ? 0 : 1, membership.user.name.downcase]
    end
  end

  # POST /societies/:society_slug/members
  def create
    email = params.dig(:membership, :email).to_s.strip.downcase
    user = User.find_by(email: email)

    if user.nil?
      return redirect_to society_members_path(@society), alert: "No user with that email."
    end

    if @society.memberships.exists?(user_id: user.id)
      return redirect_to society_members_path(@society),
                         alert: "#{user.name} is already a member of this society."
    end

    membership = @society.memberships.new(user: user, role: role_param)

    if membership.save
      redirect_to society_members_path(@society), notice: "#{user.name} was added to the society."
    else
      redirect_to society_members_path(@society), alert: membership.errors.full_messages.to_sentence
    end
  end

  # PATCH /societies/:society_slug/members/:id
  def update
    return redirect_with_own_role_error if @membership.user_id == current_user.id
    return redirect_with_last_officer_error if losing_last_officer?

    if @membership.update(role: role_param)
      article = @membership.officer? ? "an" : "a"
      redirect_to society_members_path(@society),
                  notice: "#{@membership.user.name} is now #{article} #{@membership.role}."
    else
      redirect_to society_members_path(@society), alert: @membership.errors.full_messages.to_sentence
    end
  end

  # DELETE /societies/:society_slug/members/:id
  def destroy
    if @membership.user_id == current_user.id
      return redirect_to society_members_path(@society),
                         alert: "You cannot remove yourself from the society."
    end
    return redirect_with_last_officer_error if @membership.officer? && @membership.last_officer?

    name = @membership.user.name
    @membership.destroy
    redirect_to society_members_path(@society), notice: "#{name} was removed from the society."
  end

  private

  def set_membership
    @membership = @society.memberships.find(params[:id])
  end

  # A member of the society who is not an officer may not manage the roster.
  def require_officer!
    return if @society.officer?(current_user)

    render_forbidden("Only officers can view the member roster.")
  end

  def role_param
    params.dig(:membership, :role).presence || "member"
  end

  # Demoting the only officer would leave the society unable to review claims.
  def losing_last_officer?
    @membership.officer? && role_param != "officer" && @membership.last_officer?
  end

  def redirect_with_own_role_error
    redirect_to society_members_path(@society), alert: "You cannot change your own role."
  end

  def redirect_with_last_officer_error
    redirect_to society_members_path(@society), alert: "The society needs at least one officer."
  end
end
