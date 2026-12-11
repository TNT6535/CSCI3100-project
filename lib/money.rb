# Converts human-entered money values ("250", "250.00", "HK$1,250.50") into
# integer cents, and formats cents for display. Money is never stored as a
# float: every amount in the database is an integer number of cents.
module Money
  CURRENCY_SYMBOL = "$"

  module_function

  # Returns an Integer number of cents, or nil when the value cannot be parsed.
  #
  #   Money.to_cents("250.00")  # => 25000
  #   Money.to_cents("twelve")  # => nil
  def to_cents(value)
    return nil if value.nil?

    normalised = value.to_s.strip
                       .delete_prefix("HK$")
                       .delete_prefix("$")
                       .delete(",")
                       .delete(" ")
    return nil if normalised.empty?

    (BigDecimal(normalised) * 100).round
  rescue ArgumentError, TypeError
    nil
  end

  # Formats integer cents for display, e.g. 25000 => "$250.00",
  # 100000 => "$1,000.00".
  def format(cents)
    return "$0.00" if cents.nil?

    cents = cents.to_i
    negative = cents.negative?
    absolute = cents.abs
    whole = absolute / 100
    fraction = absolute % 100
    grouped = whole.to_s.reverse.scan(/\d{1,3}/).join(",").reverse

    "#{negative ? '-' : ''}#{CURRENCY_SYMBOL}#{grouped}.#{fraction.to_s.rjust(2, '0')}"
  end
end
