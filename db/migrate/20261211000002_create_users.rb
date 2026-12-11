class CreateUsers < ActiveRecord::Migration[7.1]
  def change
    create_table :users do |t|
      t.string :name, null: false
      t.string :email, null: false
      t.string :password_digest, null: false
      # Platform administrators only exist to maintain demo data; they are not
      # part of the claim approval workflow.
      t.boolean :platform_admin, null: false, default: false

      t.timestamps
    end

    # Emails are normalised to lower case by the model, so a plain unique index
    # is enough to enforce case-insensitive uniqueness.
    add_index :users, :email, unique: true
  end
end
