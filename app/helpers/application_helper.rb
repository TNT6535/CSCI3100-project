module ApplicationHelper
  # Formats integer cents as money, e.g. 25000 => "$250.00".
  def money(cents)
    Money.format(cents)
  end

  # Uppercase status pill, e.g. SUBMITTED / APPROVED / REJECTED / REVISED.
  def status_badge(claim)
    content_tag(:span, claim.status.upcase, class: "badge badge-#{claim.status}")
  end

  # Uppercase role pill for memberships.
  def role_badge(role)
    content_tag(:span, role.to_s.upcase, class: "badge badge-role-#{role}")
  end

  # "12 Dec 2026" style date for tables and detail lists.
  def short_date(date)
    date&.strftime("%d %b %Y")
  end

  # "12 Dec 2026, 14:05" style timestamp.
  def short_time(time)
    time&.strftime("%d %b %Y, %H:%M")
  end
end
