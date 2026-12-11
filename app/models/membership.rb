# Joins a User to a Society and carries the role that applies inside that
# society. A user has at most one membership per society (unique index).
class Membership < ApplicationRecord
  belongs_to :user
  belongs_to :society

  # Members submit claims; officers additionally review them.
  enum :role, { member: 0, officer: 1 }, default: :member, validate: true

  validates :user_id, uniqueness: { scope: :society_id, message: "already has a role in this society" }

  delegate :name, :email, to: :user, prefix: true
end
