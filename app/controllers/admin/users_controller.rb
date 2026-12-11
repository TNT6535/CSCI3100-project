module Admin
  # User administration: list accounts, create a demo account and grant or
  # revoke the platform-administrator flag.
  class UsersController < BaseController
    def index
      @users = User.order(:name).includes(:memberships)
    end

    # GET /admin/users/new
    def new
      @user = User.new
    end

    # POST /admin/users
    def create
      @user = User.new(user_params)

      if @user.save
        redirect_to admin_users_path, notice: "#{@user.name} was created."
      else
        render :new, status: 422
      end
    end

    # PATCH /admin/users/:id — toggles the platform-administrator flag.
    def update
      @user = User.find(params[:id])
      wanted = ActiveModel::Type::Boolean.new.cast(params.dig(:user, :platform_admin))

      if @user == current_user && wanted == false
        redirect_to admin_users_path, alert: "You cannot remove your own administrator access."
      elsif @user.update(platform_admin: wanted)
        redirect_to admin_users_path, notice: "#{@user.name}'s administrator access was updated."
      else
        redirect_to admin_users_path, alert: @user.errors.full_messages.to_sentence
      end
    end

    private

    def user_params
      params.require(:user).permit(:name, :email, :password, :password_confirmation, :platform_admin)
    end
  end
end
