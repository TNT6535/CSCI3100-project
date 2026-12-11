module Claims
  # Base class for expected, user-facing claim workflow failures. Controllers
  # rescue this family and turn the message into a flash alert or 403 response.
  class Error < StandardError; end
end
