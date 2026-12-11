class CreateClaims < ActiveRecord::Migration[7.1]
  def change
    create_table :claims do |t|
      t.references :society, null: false, foreign_key: true
      t.references :claimant, null: false, foreign_key: { to_table: :users }
      t.references :reviewer, foreign_key: { to_table: :users }

      t.string :title, null: false
      t.text :description
      # 0 = transportation, 1 = meals, 2 = supplies, 3 = equipment, 4 = other.
      t.integer :category, null: false, default: 4
      t.integer :amount_cents, null: false
      t.date :spent_on, null: false
      t.string :receipt_reference, null: false
      # 0 = submitted, 1 = approved, 2 = rejected, 3 = revised.
      t.integer :status, null: false, default: 0
      t.datetime :reviewed_at
      t.text :decision_note

      # A revision points back to the claim it replaces (one revision per claim).
      t.references :previous_claim, foreign_key: { to_table: :claims }, index: false
      t.integer :revision_number, null: false, default: 1

      t.timestamps
    end

    add_index :claims, %i[society_id status]
    add_index :claims, %i[society_id claimant_id]
    add_index :claims, %i[society_id spent_on]
    add_index :claims, :previous_claim_id, unique: true
    add_check_constraint :claims, "amount_cents > 0 AND amount_cents <= 1000000", name: "claims_amount_within_limit"
    add_check_constraint :claims, "status IN (0, 1, 2, 3)", name: "claims_status_valid"
    add_check_constraint :claims, "category IN (0, 1, 2, 3, 4)", name: "claims_category_valid"
    add_check_constraint :claims, "revision_number >= 1", name: "claims_revision_number_positive"
  end
end
