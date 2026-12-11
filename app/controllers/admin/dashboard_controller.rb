module Admin
  # Landing page of the platform administration area: society overview, user
  # overview and the forms used to create societies / assign memberships.
  class DashboardController < BaseController
    def show
      @societies = Society.order(:name)
      @users = User.order(:name).includes(:memberships)
    end
  end
end
