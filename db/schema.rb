# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[7.1].define(version: 2026_12_11_000005) do
  create_table "budget_entries", force: :cascade do |t|
    t.integer "society_id", null: false
    t.integer "claim_id", null: false
    t.integer "approved_by_id", null: false
    t.integer "amount_cents", null: false
    t.datetime "approved_at", null: false
    t.string "memo"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["approved_by_id"], name: "index_budget_entries_on_approved_by_id"
    t.index ["claim_id"], name: "index_budget_entries_on_claim_id", unique: true
    t.index ["society_id"], name: "index_budget_entries_on_society_id"
    t.check_constraint "amount_cents < 0", name: "budget_entries_amount_negative"
  end

  create_table "claims", force: :cascade do |t|
    t.integer "society_id", null: false
    t.integer "claimant_id", null: false
    t.integer "reviewer_id"
    t.string "title", null: false
    t.text "description"
    t.integer "category", default: 4, null: false
    t.integer "amount_cents", null: false
    t.date "spent_on", null: false
    t.string "receipt_reference", null: false
    t.integer "status", default: 0, null: false
    t.datetime "reviewed_at"
    t.text "decision_note"
    t.integer "previous_claim_id"
    t.integer "revision_number", default: 1, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["claimant_id"], name: "index_claims_on_claimant_id"
    t.index ["previous_claim_id"], name: "index_claims_on_previous_claim_id", unique: true
    t.index ["reviewer_id"], name: "index_claims_on_reviewer_id"
    t.index ["society_id", "claimant_id"], name: "index_claims_on_society_id_and_claimant_id"
    t.index ["society_id", "spent_on"], name: "index_claims_on_society_id_and_spent_on"
    t.index ["society_id", "status"], name: "index_claims_on_society_id_and_status"
    t.index ["society_id"], name: "index_claims_on_society_id"
    t.check_constraint "amount_cents > 0 AND amount_cents <= 1000000", name: "claims_amount_within_limit"
    t.check_constraint "category IN (0, 1, 2, 3, 4)", name: "claims_category_valid"
    t.check_constraint "revision_number >= 1", name: "claims_revision_number_positive"
    t.check_constraint "status IN (0, 1, 2, 3)", name: "claims_status_valid"
  end

  create_table "memberships", force: :cascade do |t|
    t.integer "user_id", null: false
    t.integer "society_id", null: false
    t.integer "role", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["society_id"], name: "index_memberships_on_society_id"
    t.index ["user_id", "society_id"], name: "index_memberships_on_user_id_and_society_id", unique: true
    t.index ["user_id"], name: "index_memberships_on_user_id"
    t.check_constraint "role IN (0, 1)", name: "memberships_role_valid"
  end

  create_table "societies", force: :cascade do |t|
    t.string "name", null: false
    t.string "slug", null: false
    t.text "description"
    t.integer "budget_cents", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_societies_on_name", unique: true
    t.index ["slug"], name: "index_societies_on_slug", unique: true
    t.check_constraint "budget_cents >= 0", name: "societies_budget_cents_non_negative"
  end

  create_table "users", force: :cascade do |t|
    t.string "name", null: false
    t.string "email", null: false
    t.string "password_digest", null: false
    t.boolean "platform_admin", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
  end

  add_foreign_key "budget_entries", "claims"
  add_foreign_key "budget_entries", "societies"
  add_foreign_key "budget_entries", "users", column: "approved_by_id"
  add_foreign_key "claims", "claims", column: "previous_claim_id"
  add_foreign_key "claims", "societies"
  add_foreign_key "claims", "users", column: "claimant_id"
  add_foreign_key "claims", "users", column: "reviewer_id"
  add_foreign_key "memberships", "societies"
  add_foreign_key "memberships", "users"
end
