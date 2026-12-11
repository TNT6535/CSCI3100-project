# Testing Strategy

The project is developed with **TDD** (unit tests with RSpec) and **BDD**
(acceptance tests written in Gherkin with Cucumber). Features are written
before their implementation; see `features/`.

## Layers

| Layer | Tool | Location | What it proves |
| --- | --- | --- | --- |
| Acceptance / BDD | Cucumber + Capybara (`rack_test`) | `features/` | User stories end to end through the web UI: submit, review, revise, isolation. |
| Unit / domain | RSpec model & service specs | `spec/models`, `spec/services` | Validations, status machine, budget arithmetic, BR-2/3/4/7. |
| Request / integration | RSpec request specs | `spec/requests` | Authentication, role enforcement, direct-URL access control, organization isolation, filtering. |
| Coverage | SimpleCov | `coverage/` | Line and branch coverage of `app/`. |

## Commands

```bash
bundle exec rspec                 # unit + request specs
bundle exec cucumber              # acceptance tests
COVERAGE=true bundle exec rspec   # writes coverage/index.html
bundle exec rails ci              # everything CI runs (see lib/tasks/ci.rake)
```

## Coverage target

At least 80% of application code (`app/`), enforced by SimpleCov's
`minimum_coverage` for both line and branch coverage. The HTML report is written
to `coverage/index.html`; the latest local run reports ~98% line coverage and
~89% branch coverage. Coverage is measured by the RSpec suite
(`COVERAGE=true bundle exec rspec`), which exercises the models, services,
controllers and views; Cucumber adds end-to-end verification on top.

## Important failure cases that must stay covered

* A claimant cannot approve their own claim (BR-2).
* A second approval writes no second ledger entry (BR-3).
* An approval larger than the remaining balance is refused (BR-4).
* An approved claim cannot be edited or revised (BR-5).
* A member cannot read another society's claim by guessing its URL (BR-1/BR-6).
* Invalid input (zero/negative/oversized amount, bad date, missing receipt) never persists (BR-8).
