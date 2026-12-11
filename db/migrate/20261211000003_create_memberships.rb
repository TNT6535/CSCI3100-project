class CreateMemberships < ActiveRecord::Migration[7.1]
  def change
    create_table :memberships do |t|
      t.references :user, null: false, foreign_key: true
      t.references :society, null: false, foreign_key: true
      # 0 = member, 1 = officer. See Membership#role enum.
      t.integer :role, null: false, default: 0

      t.timestamps
    end

    # One role per user per society.
    add_index :memberships, %i[user_id society_id], unique: true
    add_check_constraint :memberships, "role IN (0, 1)", name: "memberships_role_valid"
  end
end
