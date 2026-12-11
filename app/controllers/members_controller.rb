# The society roster. Officers use it to see who can submit claims; members
# must not be able to enumerate the society's membership.
class MembersController < ApplicationController
  before_action :set_society

  def index
    return render_forbidden("Only officers can view the member roster.") unless @society.officer?(current_user)

    @memberships = @society.memberships.includes(:user).sort_by do |membership|
      [membership.officer? ? 0 : 1, membership.user.name.downcase]
    end
  end
end
