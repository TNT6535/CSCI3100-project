# Student Society Expense Claims (CSCI 3100 Course Project)

> **Course Demonstration Notice:** This application is a student course
> demonstration built for CSCI 3100 (Fall 2026) at The Chinese University of
> Hong Kong. It is **not** an official CUHK service, processes **no real
> payments**, and uses synthetic/fictional expense data only.

## Project Overview

- **Author:** Lau Chi Hin (Solo)
- **Chosen Topic:** Option C — Student society expense claims
- **Repository:** https://github.com/TNT6535/CSCI3100-project.git
- **Submitted Commit SHA:** `d22d2d612c3883f106e0c037770ff104d5651c21`
- **Deployed URL:** https://csci3100-expense-claims.onrender.com
- **CI Run:** https://github.com/TNT6535/CSCI3100-project/actions/runs/48742669955

A small multi-tenant SaaS application: students submit fictional expense claims
to their own society, society officers review them, and every society keeps a
separate simulated budget ledger. At least two societies are seeded for the
demonstration, and each society's members, claims and budget stay private.

## Demo Accounts

Every demo account uses the password **`password123`**. They are created by
`bundle exec rails db:seed`.

| Role | Email | Society |
| --- | --- | --- |
| Officer | `olivia@example.com` | Computer Science Society |
| Member | `alice@example.com` | Computer Science Society |
| Member | `ben@example.com` | Computer Science Society |
| Officer | `owen@example.com` | Business Society |
| Member | `carol@example.com` | Business Society |
| Member | `dan@example.com` | Business Society |
| Platform administrator | `admin@example.com` | — (admin area only) |

## Implemented Features & Business Rules

The three proposal user stories are implemented end to end and covered by
Gherkin acceptance tests in [`features/`](features/):

1. **Submit a claim** (`features/submit_expense_claim.feature`) — a member
   records a fictional expense with an amount, category, date and receipt
   reference; the claim is created as `SUBMITTED` in the member's society and is
   visible only to that member and that society's officers.
2. **Review a claim** (`features/review_expense_claim.feature`) — an officer
   approves or rejects a pending claim. Approval writes **one** negative budget
   ledger entry and updates the available balance; rejection requires a note.
3. **Revise a rejected claim** (`features/revise_rejected_claim.feature`) — the
   claimant corrects the amount/receipt and resubmits. This creates a **new**
   claim with status `REVISED`, linked to the rejected one through
   `previous_claim_id` and `revision_number`, which can be reviewed again.

Supporting features:

- **Authentication** — cookie sessions with bcrypt password hashing, sign-in and
  sign-out (`features/authentication.feature`).
- **Roles and server-side enforcement** — `Member` and `Officer` roles are
  stored per society on `Membership`; every request re-checks the role and the
  society, including direct URLs and crafted POST requests.
- **Organization isolation** — claims, memberships and ledger entries belong to
  exactly one society; a user only reaches societies they belong to and
  cross-society URLs return 404 (`features/organization_isolation.feature`).
- **Search and filtering** — the claims list filters by free-text search,
  status, category, claimant name, amount range and date range
  (`features/search_and_filter_claims.feature`).
- **Member management** — officers add existing users to their society by email,
  promote/demote members between `Member` and `Officer`, and remove members
  while keeping their historical claims (`features/manage_society_members.feature`).
  The last officer can never be removed or demoted, and officers cannot change
  their own role.
- **Platform administration** — a `platform_admin` area creates societies and
  demo users, edits simulated budgets, assigns memberships across societies and
  grants administrator access (`features/platform_admin.feature`). Budgets can
  be raised at any time but never lowered below the amount already approved.
- **Budget ledger** — a read-only page shows the allocation, approved spending,
  available balance and every approval entry.
- **Member roster** — officers can see who belongs to their society.

### Business rules implemented and tested

| ID | Rule | Where enforced | Test coverage |
| --- | --- | --- | --- |
| BR-1 | Organization isolation, including direct URLs | scoped controllers, `Society#claims_for` | request specs, Cucumber isolation feature |
| BR-2 | A claimant cannot approve or reject their own claim | `Claims::Approve`, `Claims::Reject` | service specs, Cucumber |
| BR-3 | Approval updates the budget at most once | unique index on `budget_entries.claim_id` + status guard | service/request specs, Cucumber |
| BR-4 | An approval may not exceed the available balance | `Claims::Approve` inside a row-locked transaction | service/request specs, Cucumber |
| BR-5 | Approved claims cannot be edited or revised | `Claim#editable_by?`, `Claims::Revise`, controllers | model/request specs, Cucumber |
| BR-6 | Only officers review; only the claimant edits/revises; members see only their own claims | policies in models/services and scoped queries | request specs, Cucumber |
| BR-7 | Rejected claims can be revised and reviewed again | `Claims::Revise` | service specs, Cucumber |
| BR-8 | Invalid input is rejected with visible errors | model validations | model/request specs, Cucumber |
| BR-9 | Only officers manage membership; the last officer is protected; officers cannot change their own role | `MembersController`, `Membership#last_officer?` | request specs, Cucumber |
| BR-10 | Platform settings (societies, budgets, users, admin access) are administrator-only; budgets cannot fall below approved spending | `Admin::BaseController`, `Society` budget validation | request specs, Cucumber |

The full domain specification (entities, status machine, permission matrix,
route map) lives in [`specs/domain.md`](specs/domain.md); the testing approach
is described in [`specs/testing-strategy.md`](specs/testing-strategy.md).

## Runtime Versions

| Component | Version |
| --- | --- |
| Ruby | 3.3.14 (CI/Render; local development ran 3.3.8) |
| Rails | 7.1.6 |
| Database | SQLite 3 (`sqlite3` gem 2.10) |
| Web server | Puma 8.2 |
| Unit tests | RSpec 7.1 (`rspec-rails`) |
| Acceptance tests | Cucumber 9.2 (`cucumber-rails`), Capybara 3.40 |
| Coverage | SimpleCov 0.22 |

CI and Render use **Ruby 3.3.14** (`.ruby-version` and the `RUBY VERSION` entry in
`Gemfile.lock`; Render reads the lockfile first). The Gemfile accepts the whole
3.3 series so a local 3.3.x also works. If `bundle install` rewrites the
lockfile's `RUBY VERSION` to your local patch level, set it back to 3.3.14
before pushing.

## Setup, Seeding, Run & Test

Prerequisites: Ruby 3.3.x and Bundler. Node.js is not required (import maps are
used for the small amount of JavaScript).

```bash
# 1. Install dependencies
bundle install

# 2. Configure environment variables (do not commit secrets)
cp .env.example .env

# 3. Prepare the database and seed demo data (>= 2 societies, both roles)
bundle exec rails db:prepare
bundle exec rails db:seed

# 4. Run the application locally
bundle exec rails server
# then open http://localhost:3000 and sign in with a demo account

# 5. Run the unit/request tests and the acceptance tests
bundle exec rails db:test:prepare
bundle exec rspec
bundle exec cucumber
```

`bundle exec rails ci` runs exactly what GitHub Actions runs: RSpec followed by
Cucumber.

### Coverage

Coverage is measured with SimpleCov over `app/` and enforced at 80% (line and
branch) in `spec/support/coverage.rb`:

```bash
COVERAGE=true bundle exec rspec
# HTML report: coverage/index.html
```

The last local run reports **97.4% line coverage (557/572)** and **87.4% branch
coverage (180/206)**. The RSpec suite covers models, services, controllers and
views; Cucumber then verifies the user-facing workflows in a browser-like
session.

## Example TDD/BDD Iteration

User story 2 ("As a society officer I want to approve or reject claims…") was
implemented test-first:

1. **Feature (BDD):** `features/review_expense_claim.feature` was written first:
   *Given a submitted claim for HK$300 and an available balance of HK$1,000,
   when I approve, the claim becomes APPROVED, the ledger gains one −300 entry
   and the available balance becomes HK$700.* Additional scenarios cover
   self-approval, overspending and a second approval.
2. **Unit test (TDD, red):** `spec/services/claims/approve_spec.rb` encoded the
   rules before the service existed — approve once, refuse self-approval (BR-2),
   refuse a second approval without a second ledger entry (BR-3), and refuse an
   amount larger than the remaining balance (BR-4).
3. **Implementation (green):** `Claims::Approve` was added with a society row
   lock, a status guard and a unique index on `budget_entries.claim_id` as the
   last line of defence.
4. **Refactor/verify:** the request specs and the Cucumber scenario were run
   together (`bundle exec rails ci`); all passed, and the coverage report confirmed the
   new service was exercised.

The same order (feature → unit/request specs → implementation) was used for the
claim lifecycle, organization isolation and the permission checks.

## Continuous Integration

[`.github/workflows/ci.yml`](.github/workflows/ci.yml) runs on every push and
pull request:

1. install dependencies with `ruby/setup-ruby` (Ruby 3.3.x; `3.3` resolves to 3.3.14),
2. `bundle exec rails db:test:prepare`,
3. `bundle exec rails zeitwerk:check`,
4. `bundle exec rspec` (with coverage), and
5. `bundle exec cucumber --publish-quiet`.

CI run link for the submitted version:
https://github.com/TNT6535/CSCI3100-project/actions/runs/48742669955.

## Deployment

Deployed URL: **https://csci3100-expense-claims.onrender.com**

The application is deployed on **Render** (free Ruby web service) through the
[`render.yaml`](render.yaml) blueprint. Render builds with
`bundle install && rails assets:precompile`, then starts with
`rake deploy:boot && rails server`:

- `rake deploy:boot` runs `db:prepare` and loads the demo seeds when the
  database is empty, so a fresh instance always has the demo societies,
  accounts and claims.
- `SECRET_KEY_BASE` is generated by Render; `RAILS_ENV=production`,
  `RAILS_SERVE_STATIC_FILES=true` and `WEB_CONCURRENCY=1` are set in the
  blueprint.
- Render's free plan has an **ephemeral disk**, so the SQLite file is rebuilt
  (and re-seeded) on each deploy or restart. Data created during a session is
  not kept across restarts. For persistence, attach a Render disk or move to a
  volume-based host and set `SQLITE_DATABASE_PATH` (for example
  `/data/production.sqlite3`).

Deploy steps:

1. Push the repository to GitHub.
2. In Render: **New → Blueprint**, select this repository, and apply
   `render.yaml`.
3. Wait for the first deploy to finish, open `https://<service>.onrender.com`,
   sign in with a demo account and verify the workflow.
4. Put the URL in this README (the `Deployed URL` line above) and in the
   course submission.

A manual Render web service (without the blueprint) uses:

```text
Environment:     Ruby
Build command:   bundle install && bundle exec rails assets:precompile && bundle exec rails assets:clean
Start command:   bundle exec rake deploy:boot && bundle exec rails server -b 0.0.0.0 -p $PORT
Health check:    /up
Environment vars: RAILS_ENV=production, RAILS_SERVE_STATIC_FILES=true,
                  WEB_CONCURRENCY=1, SECRET_KEY_BASE=<generated>
```

The deployment keeps the course-demonstration banner visible on every page and
does not claim official CUHK status.

## Known Limitations

- Receipts are **fictional references** (a filename/identifier); no file upload,
  no image storage and no real reimbursement.
- One flat budget per society; no term-by-term or category budgets.
- No email/push notifications; officers see pending claims on the dashboard.
- No pagination — lists are sized for the demo data set.
- Authentication is session-based with no password reset, registration or
  multi-factor login; demo accounts are seeded.
- Single currency (HKD-style formatting) and no exchange handling.
- The platform-administrator area creates accounts with a password chosen by the
  administrator; there is no invitation email or self-service sign-up.
- Not hardened for production use (SQLite, no background job queue, no audit
  log beyond the immutable budget ledger).

## Reused Code, Libraries and AI Acknowledgement

- **Framework skeleton:** generated with `rails new` (Rails 7.1.6, MIT licence)
  and then edited for this project.
- **Libraries:** Rails, Puma, SQLite3, bcrypt, importmap/turbo/stimulus,
  RSpec, FactoryBot, Cucumber, Capybara, DatabaseCleaner and SimpleCov — all
  used under their open-source licences. No third-party application code or
  past CSCI 3100 project code was copied or adapted.
- **AI assistance:** an AI coding agent (DeepSeek Harness) was used as a
  pair-programmer for project scaffolding, writing the Gherkin features and
  tests, implementation drafts, and documentation. All generated code was
  reviewed, run locally (`bundle exec rails ci`) and corrected by the student, who is
  responsible for the correctness, testing and originality of the submission.

## Development steps with AI

> Steps skiping some part of implementation such as `Data layer`.

1. Write AGENTS.md and provide background informations (requirements and proposal) of this project. Explicit constraints project direction.
2. (AI) Produces `specs/domain.md`, `specs/testing-strategy.md`. Human comfirmed.
3. Implement Gherkin of 3 user stories.
4. Implementation `model/service/request specs`and use AI implementation till pass. Then add the Cucumber step definitions.
5. Human testing and debug.
6. (AI) Add new functions and (Human) test to improve user-friendly.
7. GitHub Actions + SimpleCov to fix Ruby/linux platform issue.
8. Deploy the app to web service. (`render.yaml` + `deploy:boot`)
9. Fix remaining bugs that discovered.
10. Complete `README.md`, commit/push, submit SHA and demo recording.

## AI Collaboration Methods

> AI was provided requirements, AGENTS.md and user stories; Implement every function with feature/spec -> code implementation; Human check diff, run test, perform manual verification and corrections, and take responsibility for accuracy.

## Repository Layout

```
app/
  controllers/        sessions, dashboard, claims, reviews, revisions, budgets, members
  controllers/admin/  platform administration (societies, users, memberships)
  models/             Society, User, Membership, Claim, BudgetEntry
  services/claims/    Approve, Reject, Revise + domain errors
  views/              ERB UI (dashboard, claims, budget, members, admin, auth)
  assets/             plain CSS
features/             Gherkin acceptance tests + step definitions
spec/                 RSpec model, service and request specs + factories
specs/                domain specification and testing strategy
db/                   migrations, schema, demo seeds
lib/money.rb          cents parsing/formatting
lib/tasks/ci.rake     `bundle exec rails ci`
lib/tasks/deploy.rake first-boot database preparation and demo seeding
render.yaml           Render deployment blueprint
```
