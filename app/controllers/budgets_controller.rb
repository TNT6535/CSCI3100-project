# Read-only view of a society's simulated budget and its approval ledger.
# Every member can see it; only officers can add entries (via approvals).
class BudgetsController < ApplicationController
  before_action :set_society

  def show
    @entries = @society.budget_entries.includes(:claim, :approved_by).order(approved_at: :desc)
  end
end
