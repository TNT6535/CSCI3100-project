module Claims
  # Raised when the requested state change is not legal for the current status.
  class InvalidTransition < Error; end
end
