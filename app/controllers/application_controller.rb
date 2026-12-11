# Base controller. Provides cookie-based authentication and the shared
# authorization helpers used by every society-scoped controller.
class ApplicationController < ActionController::Base
  helper_method :current_user, :signed_in?

  # Every page except sign-in requires a session.
  before_action :require_login

  # A record outside the current user's societies is reported as not found, so
  # its existence is never revealed (BR-1).
  rescue_from ActiveRecord::RecordNotFound, with: :render_not_found

  private

  # The signed-in user, loaded once per request from the session cookie.
  def current_user
    @current_user ||= User.find_by(id: session[:user_id]) if session[:user_id]
  end

  def signed_in?
    current_user.present?
  end

  def require_login
    return if signed_in?

    redirect_to login_path, alert: "Please sign in to continue."
  end

  # Loads the society from the slug, but only if the current user belongs to it.
  # A society the user does not belong to is indistinguishable from no society.
  def set_society
    @society = current_user.societies.find_by!(slug: params[:society_slug])
  end

  # Renders the generic "not found" page with a 404 status.
  def render_not_found
    render "errors/not_found", status: :not_found
  end

  # Renders the generic "forbidden" page with a 403 status. Used when the user
  # is authenticated but lacks the role required for the action (BR-6).
  def render_forbidden(message = "You are not allowed to do that.")
    @message = message
    render "errors/forbidden", status: :forbidden
  end
end
