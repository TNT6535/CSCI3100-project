module Claims
  # Raised when a claim has already received a decision (BR-3). Also raised when
  # the database unique index rejects a second ledger entry for the same claim.
  class AlreadyReviewed < Error; end
end
