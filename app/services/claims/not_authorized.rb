module Claims
  # Raised when the actor does not hold the role required for the action
  # (for example a member trying to review, or a non-claimant trying to revise).
  class NotAuthorized < Error; end
end
