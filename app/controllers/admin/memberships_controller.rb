module Admin
  # Assign an existing user to a society (any role) or remove a membership.
  # These are the platform-level equivalents of the officer roster actions.
  class MembershipsController < BaseController
    # POST /admin/memberships
    def create
      user = User.find_by(email: params.dig(:membership, :email).to_s.strip.downcase)
      society = Society.find_by(id: params.dig(:membership, :society_id))
      role = params.dig(:membership, :role).presence || "member"

      return redirect_to(admin_root_path, alert: "No user with that email.") if user.nil?
      return redirect_to(admin_root_path, alert: "Choose a society.") if society.nil?

      membership = society.memberships.new(user: user, role: role)

      if membership.save
        redirect_to admin_root_path, notice: "#{user.name} was added to #{society.name}."
      else
        redirect_to admin_root_path, alert: membership.errors.full_messages.to_sentence
      end
    end

    # DELETE /admin/memberships/:id
    def destroy
      membership = Membership.find(params[:id])
      user = membership.user
      society = membership.society

      if membership.user_id == current_user.id
        redirect_to admin_root_path, alert: "You cannot remove your own membership."
      elsif membership.officer? && membership.last_officer?
        redirect_to admin_root_path, alert: "The society needs at least one officer."
      else
        membership.destroy
        redirect_to admin_root_path, notice: "#{user.name} was removed from #{society.name}."
      end
    end
  end
end
