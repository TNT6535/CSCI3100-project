FactoryBot.define do
  factory :society do
    sequence(:name) { |n| "Demo Society #{n}" }
    sequence(:slug) { |n| "demo-society-#{n}" }
    description { "A fictional student society used for the course demo." }
    budget_cents { 100_000 }
  end

  factory :user do
    sequence(:name) { |n| "Demo User #{n}" }
    sequence(:email) { |n| "demo.user#{n}@example.com" }
    password { "password123" }
    password_confirmation { "password123" }
  end

  factory :membership do
    user
    society
    role { :member }
  end

  factory :claim do
    transient do
      # Role granted to the claimant inside the society.
      claimant_role { :member }
    end

    society
    association :claimant, factory: :user
    title { "Taxi fare to the venue" }
    description { "Fictional expense used for acceptance and unit tests." }
    category { :transportation }
    amount_cents { 25_000 }
    spent_on { Date.current - 1 }
    receipt_reference { "receipt-001.pdf" }
    status { :submitted }
    revision_number { 1 }

    # The claimant must belong to the society before the claim can be saved.
    after(:build) do |claim, evaluator|
      next if claim.society.nil? || claim.claimant.nil?
      next if claim.society.memberships.exists?(user_id: claim.claimant_id)

      claim.society.memberships.create!(user: claim.claimant, role: evaluator.claimant_role)
    end

    trait :rejected do
      status { :rejected }
      association :reviewer, factory: :user
      reviewed_at { Time.current }
      decision_note { "Missing itemised receipt." }
    end

    trait :approved do
      status { :approved }
      association :reviewer, factory: :user
      reviewed_at { Time.current }
    end
  end

  factory :budget_entry do
    claim
    society { claim.society }
    association :approved_by, factory: :user
    amount_cents { -25_000 }
    approved_at { Time.current }
    memo { "Approved claim" }
  end
end
