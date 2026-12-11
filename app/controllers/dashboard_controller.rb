# The landing page: one card per society the signed-in user belongs to, with
# the role, the available budget and the status of the user's own claims.
class DashboardController < ApplicationController
  def show
    @memberships = current_user.memberships.includes(:society).to_a
    @societies = @memberships.map(&:society)

    # Pre-compute per-society counts so the view does not issue N+1 queries.
    @claim_counts = @societies.index_with do |society|
      society.claims_for(current_user).group(:status).count
    end
    @pending_review_counts = @societies.index_with do |society|
      next 0 unless society.officer?(current_user)

      society.claims.awaiting_review.count
    end
  end
end
