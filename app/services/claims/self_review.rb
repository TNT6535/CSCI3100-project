module Claims
  # Raised when a claimant tries to review their own claim (BR-2).
  class SelfReview < Error; end
end
