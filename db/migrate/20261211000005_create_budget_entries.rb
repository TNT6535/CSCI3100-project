class CreateBudgetEntries < ActiveRecord::Migration[7.1]
  def change
    create_table :budget_entries do |t|
      t.references :society, null: false, foreign_key: true
      # index: false because the unique index below is the one we need.
      t.references :claim, null: false, foreign_key: true, index: false
      t.references :approved_by, null: false, foreign_key: { to_table: :users }

      # Debits are stored as negative amounts, e.g. -25000 for HK$250.00.
      t.integer :amount_cents, null: false
      t.datetime :approved_at, null: false
      t.string :memo

      t.timestamps
    end

    # BR-3: a claim can consume the budget at most once, enforced by the database.
    add_index :budget_entries, :claim_id, unique: true
    add_check_constraint :budget_entries, "amount_cents < 0", name: "budget_entries_amount_negative"
  end
end
