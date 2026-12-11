module Admin
  # Base controller for the platform-administration area. Only users flagged
  # as platform administrators may pass; everyone else gets a 403 page.
  class BaseController < ApplicationController
    before_action :require_platform_admin

    private

    def require_platform_admin
      return if current_user.platform_admin?

      render_forbidden("Platform administrators only.")
    end
  end
end
