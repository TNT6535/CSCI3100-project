class CreateSocieties < ActiveRecord::Migration[7.1]
  def change
    create_table :societies do |t|
      t.string :name, null: false
      t.string :slug, null: false
      t.text :description
      t.integer :budget_cents, null: false, default: 0

      t.timestamps
    end

    add_index :societies, :name, unique: true
    add_index :societies, :slug, unique: true
    add_check_constraint :societies, "budget_cents >= 0", name: "societies_budget_cents_non_negative"
  end
end
