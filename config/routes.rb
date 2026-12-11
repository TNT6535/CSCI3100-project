Rails.application.routes.draw do
  # Health check for deployment platforms (also used by CI smoke tests).
  get "up" => "rails/health#show", as: :rails_health_check

  # Every signed-in user lands on their dashboard of societies.
  root "dashboard#show"

  # Session (authentication).
  get    "login"  => "sessions#new",     as: :login
  post   "login"  => "sessions#create"
  delete "logout" => "sessions#destroy", as: :logout

  # Societies are addressed by slug. Everything below is nested so that every
  # URL carries the tenant and access can be checked before loading a record.
  resources :societies, only: [], param: :slug do
    resources :claims, only: %i[index new create show edit update] do
      member do
        # Review actions live in their own controllers.
        post :approve, to: "claim_reviews#approve", as: :approve
        post :reject,  to: "claim_reviews#reject",  as: :reject
        # Revising creates a new claim, so it has a form (GET) and a create (POST).
        get  :revise,  to: "claim_revisions#new",    as: :new_revision
        post :revise,  to: "claim_revisions#create", as: :revision
      end
    end

    # Member-facing budget summary and ledger.
    resource :budget, only: :show, controller: "budgets"

    # Officer-only roster: list, add, change role, remove.
    resources :members, only: %i[index create update destroy]
  end

  # Platform administration. Only users with platform_admin = true may enter.
  namespace :admin do
    root "dashboard#show"

    resources :societies, only: %i[new create edit update]
    resources :users, only: %i[index new create update]
    resources :memberships, only: %i[create destroy]
  end
end
