# Sign-in and sign-out. Authentication is a cookie session; role checks happen
# on every request through the society-scoped controllers.
class SessionsController < ApplicationController
  # The sign-in form must be reachable without a session.
  skip_before_action :require_login, only: %i[new create]

  def new
    redirect_to root_path if signed_in?
  end

  def create
    # authenticate_by checks the password in constant time and avoids leaking
    # whether the email exists.
    user = User.authenticate_by(
      email: params[:email].to_s.strip.downcase,
      password: params[:password].to_s
    )

    if user
      # A fresh session id prevents session fixation.
      reset_session
      session[:user_id] = user.id
      redirect_to root_path, notice: "Signed in as #{user.name}."
    else
      flash.now[:alert] = "Invalid email or password."
      render :new, status: 422
    end
  end

  def destroy
    reset_session
    redirect_to login_path, notice: "Signed out."
  end
end
