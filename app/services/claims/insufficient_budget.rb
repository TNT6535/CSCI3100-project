module Claims
  # Raised when an approval would spend more than the remaining balance (BR-4).
  class InsufficientBudget < Error; end
end
