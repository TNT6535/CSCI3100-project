Feature: Submit an expense claim
  As a society member
  I want to record a fictional expense with an amount and a receipt reference
  So that an officer of my society can review it

  Background:
    Given a society named "Computer Science Society" with a budget of "1,000.00"
    And a society named "Business Society" with a budget of "500.00"
    And a member named "Alice Chan" with email "alice@example.com" in "Computer Science Society"
    And a member named "Ben Wong" with email "ben@example.com" in "Computer Science Society"
    And an officer named "Olivia Officer" with email "olivia@example.com" in "Computer Science Society"

  Scenario: A member submits a transportation claim
    Given I am signed in as "alice@example.com"
    When I submit a claim with:
      | title    | MTR fare to campus |
      | category | Transportation     |
      | amount   | 250.00             |
      | receipt  | receipt-001.pdf    |
    Then I should see "Claim submitted."
    And I should see "SUBMITTED"
    And the claim "MTR fare to campus" should have status "SUBMITTED"
    And the claim "MTR fare to campus" should have amount "250.00"
    And the claim "MTR fare to campus" should belong to "Computer Science Society"
    And the claim "MTR fare to campus" should be claimed by "alice@example.com"

  Scenario: A claim without a receipt reference is rejected
    Given I am signed in as "alice@example.com"
    When I submit a claim with:
      | title    | Taxi to the venue |
      | category | Transportation   |
      | amount   | 90.00             |
      | receipt  |                   |
    Then I should see "Receipt reference can't be blank"
    And the claim "Taxi to the venue" should not exist

  Scenario: A claim with a zero amount is rejected
    Given I am signed in as "alice@example.com"
    When I submit a claim with:
      | title    | Free samples |
      | category | Supplies     |
      | amount   | 0.00         |
      | receipt  | receipt-002.pdf |
    Then I should see "Amount must be greater than 0"
    And the claim "Free samples" should not exist

  Scenario: A claim with an invalid amount is rejected
    Given I am signed in as "alice@example.com"
    When I submit a claim with:
      | title    | Typo amount |
      | category | Meals       |
      | amount   | twelve      |
      | receipt  | receipt-003.pdf |
    Then I should see "Amount is not a number"
    And the claim "Typo amount" should not exist

  Scenario: A claim dated in the future is rejected
    Given I am signed in as "alice@example.com"
    When I submit a claim dated "tomorrow" with:
      | title    | Future dinner |
      | category | Meals         |
      | amount   | 120.00        |
      | receipt  | receipt-004.pdf |
    Then I should see "Spent on can't be in the future"
    And the claim "Future dinner" should not exist

  Scenario: A member cannot read another member's claim
    Given a submitted claim "Ben's lunch" for "45.00" by "ben@example.com"
    And I am signed in as "alice@example.com"
    When I visit the claim page for "Ben's lunch"
    Then I should be denied access
    And I should not see "Ben's lunch"
