# Domain Specification — Student Society Expense Claims

This document is the single source of truth for the data model and the
business rules implemented by the application. Feature files in `features/`
and automated tests in `spec/` must agree with this document.

The application is a **course demonstration** for CSCI 3100 (CUHK). It stores
only fictional amounts and sample receipts and never processes real payments.

## Roles

| Role | Scope | Meaning |
| --- | --- | --- |
| Member | per society (membership) | A student who belongs to a society and may submit expense claims. |
| Officer | per society (membership) | A member who may additionally review (approve / reject) claims of that society. |

Roles are **memberships**, not global user flags: the same user may be a member
of Society A and an officer of Society B. A third, platform-level flag
(`users.platform_admin`) exists only to administer demo data and is **not** used
by any claim workflow.

## Entities

### Society (tenant / organization)

| Column | Type | Notes |
| --- | --- | --- |
| `name` | string | required, unique |
| `slug` | string | required, unique, used in URLs (`/societies/cs-society-a/...`) |
| `description` | text | optional |
| `budget_cents` | integer | the funded allocation, `>= 0`; stored in cents |
| `created_at` / `updated_at` | datetime | |

A society owns its memberships, claims and budget ledger entries. No record may
change its `society_id` after creation.

### User

| Column | Type | Notes |
| --- | --- | --- |
| `name` | string | required |
| `email` | string | required, unique, case-insensitive |
| `password_digest` | string | `has_secure_password` (bcrypt) |
| `platform_admin` | boolean | default `false`; demo administration only |

### Membership

Join table between `User` and `Society` carrying the role.

| Column | Type | Notes |
| --- | --- | --- |
| `user_id` | FK | required |
| `society_id` | FK | required |
| `role` | enum | `member` (0) or `officer` (1), default `member` |

Unique index on `(user_id, society_id)`: a user has exactly one role per society.

### Claim

| Column | Type | Notes |
| --- | --- | --- |
| `society_id` | FK | required, immutable |
| `claimant_id` | FK → users | the submitter, required, immutable |
| `title` | string | required, 3–120 chars |
| `description` | text | optional, ≤ 2000 chars |
| `category` | enum | `transportation`, `meals`, `supplies`, `equipment`, `other` |
| `amount_cents` | integer | required, `> 0`, `<= 1_000_000` (HK$10,000.00) |
| `spent_on` | date | required, not in the future |
| `receipt_reference` | string | required; fictional receipt id / filename |
| `status` | enum | `submitted` (0), `approved` (1), `rejected` (2), `revised` (3) |
| `reviewer_id` | FK → users | set when approved or rejected |
| `reviewed_at` | datetime | set when approved or rejected |
| `decision_note` | text | required when rejecting, optional when approving |
| `previous_claim_id` | FK → claims | set on a revision; **at most one revision per claim** (unique index) |
| `revision_number` | integer | starts at `1`, incremented per revision |

### BudgetEntry (ledger)

One immutable ledger row per approved claim.

| Column | Type | Notes |
| --- | --- | --- |
| `society_id` | FK | required |
| `claim_id` | FK | **unique** — a claim can consume budget at most once |
| `amount_cents` | integer | **negative** debit, e.g. `-25_000` |
| `approved_by_id` | FK → users | the reviewing officer |
| `approved_at` | datetime | |
| `memo` | string | human-readable description |

**Available balance** = `society.budget_cents + SUM(budget_entries.amount_cents)`
(each entry is negative). Example: allocation `100_000`, one approval
`-30_000` ⇒ available `70_000`.

## Status machine

```
                  approve
   submitted ───────────────▶ approved  (terminal)
        │  ▲
  reject│  │revise (creates a NEW claim row)
        ▼  │
     rejected ──▶ [revised claim: status = revised, revision_number + 1]
                       │
                 approve / reject
                       ▼
              approved / rejected
```

* `submitted` — waiting for an officer decision.
* `approved` — terminal; immutable; exactly one `BudgetEntry`.
* `rejected` — a decision was made; the claimant may revise it.
* `revised` — a new claim created from a rejected one; waits for a decision.

Revising **creates a new Claim row**; the rejected row is kept for history.
`previous_claim_id` links the chain and `revision_number` increases by one.

## Business rules

| ID | Rule | Enforced in |
| --- | --- | --- |
| BR-1 | **Organization isolation.** Every claim, membership and budget entry belongs to exactly one society, and users only reach societies they are a member of. Cross-society direct URLs return 404. | scoped controllers, `Claim` validations, request specs |
| BR-2 | **No self-approval.** A claimant cannot approve or reject their own claim, even when they are an officer. | `Claims::Approve`, `Claims::Reject`, `Claim#reviewable_by?` |
| BR-3 | **At most one budget update.** Approving a claim writes exactly one ledger entry; a second approval attempt fails and never writes a second entry. | unique index on `budget_entries.claim_id`, status guard + row lock |
| BR-4 | **No overspending.** An approval is refused when `amount_cents` exceeds the society's available balance; the claim stays `submitted`/`revised` and no ledger entry is written. | `Claims::Approve` inside a transaction with `society.with_lock` |
| BR-5 | **Approved claims are immutable.** Approved claims cannot be edited, revised or destroyed. | `Claim#editable_by?`, `Claims::Revise`, controllers |
| BR-6 | **Role enforcement.** Only an officer of the claim's society may approve or reject; only the claimant may edit or revise. Members see only their own claims; officers see all claims of their society. | policies / scopes, controllers, request specs |
| BR-7 | **Rejected claims are revisable and re-reviewable.** Revising a rejected claim creates one `revised` claim that can be approved or rejected again; the rejected row is kept for history. | `Claims::Revise`, unique index on `claims.previous_claim_id` |
| BR-8 | **Input validation.** Invalid amounts, categories, dates or missing receipt references are rejected with visible errors and never persist. | model validations, request specs |
| BR-9 | **Officer-managed membership.** Only an officer of a society may add, re-role or remove its members. The last officer cannot be removed or demoted, officers cannot change their own role, and removing a member keeps their historical claims. | `MembersController`, `Membership#last_officer?` |
| BR-10 | **Protected platform settings.** Only platform administrators may create societies, edit budgets, create users, assign memberships or grant administrator access. A budget can never be lowered below the amount already approved, and an administrator cannot revoke their own administrator access. | `Admin::BaseController`, `Society` budget validation |

## Permissions matrix

| Action | Member (own claim) | Member (other claim) | Officer (same society) | Officer (own claim) | Non-member | Platform admin |
| --- | --- | --- | --- | --- | --- | --- |
| View society claims | own only | ✗ 404 | all | all | ✗ 404 | (not a member) |
| Submit claim | ✓ | — | ✓ | ✓ | ✗ 404 | — |
| Edit `submitted` claim | ✓ | ✗ 404 | ✓ | ✓ | ✗ | — |
| Revise `rejected` claim | ✓ | ✗ 404 | ✓ | ✓ | ✗ | — |
| Approve / reject | ✗ 403 | ✗ 404 | ✓ | ✗ BR-2 | ✗ 404 | — |
| View budget ledger | ✓ (read-only summary) | ✗ | ✓ | ✓ | ✗ 404 | — |
| View member roster | ✗ 403 | ✗ | ✓ | ✓ | ✗ 404 | — |
| Add / re-role / remove members | ✗ 403 | ✗ | ✓ (not own role) | ✓ (not own role) | ✗ 404 | — |
| Create societies, edit budgets, manage users and memberships | ✗ 403 | ✗ 403 | ✗ 403 | ✗ 403 | ✗ 403 | ✓ |

## Search and filtering

The claims list supports filters that combine (AND):

* `q` — free text over claim `title` / `description`
* `status` — one of the four statuses
* `category` — one of the five categories
* `claimant` — claimant name substring
* `min_amount` / `max_amount` — bounds in dollars, converted to cents
* `from` / `to` — `spent_on` date range

Members' results are always restricted to their own claims; officers' results to
their own society.

## Routes (resource map)

```
GET    /societies/:society_slug/claims                     claims#index
GET    /societies/:society_slug/claims/new                 claims#new
POST   /societies/:society_slug/claims                     claims#create
GET    /societies/:society_slug/claims/:id                 claims#show
GET    /societies/:society_slug/claims/:id/edit            claims#edit
PATCH  /societies/:society_slug/claims/:id                 claims#update
POST   /societies/:society_slug/claims/:id/approve         claim_reviews#approve
POST   /societies/:society_slug/claims/:id/reject          claim_reviews#reject
GET    /societies/:society_slug/claims/:id/revise          claim_revisions#new
POST   /societies/:society_slug/claims/:id/revise          claim_revisions#create
GET    /societies/:society_slug/budget                     budgets#show
GET    /societies/:society_slug/members                    members#index
POST   /societies/:society_slug/members                    members#create
PATCH  /societies/:society_slug/members/:id                members#update
DELETE /societies/:society_slug/members/:id                members#destroy

GET    /admin                                              admin/dashboard#show
GET    /admin/societies/new                                admin/societies#new
POST   /admin/societies                                    admin/societies#create
GET    /admin/societies/:slug/edit                         admin/societies#edit
PATCH  /admin/societies/:slug                              admin/societies#update
GET    /admin/users                                        admin/users#index
GET    /admin/users/new                                    admin/users#new
POST   /admin/users                                        admin/users#create
PATCH  /admin/users/:id                                    admin/users#update
POST   /admin/memberships                                  admin/memberships#create
DELETE /admin/memberships/:id                              admin/memberships#destroy
```
