Feature: Review an expense claim
  As a society officer
  I want to approve or reject claims
  So that the society pays the correct amount and never overspends its budget

  Background:
    Given a society named "Computer Science Society" with a budget of "1,000.00"
    And a member named "Alice Chan" with email "alice@example.com" in "Computer Science Society"
    And a member named "Ben Wong" with email "ben@example.com" in "Computer Science Society"
    And an officer named "Olivia Officer" with email "olivia@example.com" in "Computer Science Society"

  Scenario: An officer approves a submitted claim and the budget is debited once
    Given a submitted claim "Lab printing" for "300.00" by "alice@example.com"
    And I am signed in as "olivia@example.com"
    When I approve the claim "Lab printing"
    Then I should see "Claim approved."
    And the claim "Lab printing" should have status "APPROVED"
    And the claim "Lab printing" should be reviewed by "olivia@example.com"
    And the society "Computer Science Society" should have 1 budget entry
    And the available balance of "Computer Science Society" should be "700.00"

  Scenario: A claimant who is also an officer cannot approve their own claim
    Given a submitted claim "Officer's own taxi" for "80.00" by "olivia@example.com"
    And I am signed in as "olivia@example.com"
    When I send a direct approval request for the claim "Officer's own taxi"
    Then I should see "You cannot approve or reject your own claim"
    And the claim "Officer's own taxi" should still have status "SUBMITTED"
    And the society "Computer Science Society" should have 0 budget entries
    And the available balance of "Computer Science Society" should be "1,000.00"

  Scenario: An approval may not exceed the available balance
    Given an approved claim "Venue deposit" for "900.00" by "alice@example.com"
    And a submitted claim "Projector rental" for "300.00" by "alice@example.com"
    And I am signed in as "olivia@example.com"
    When I approve the claim "Projector rental"
    Then I should see "exceeds the available balance"
    And the claim "Projector rental" should still have status "SUBMITTED"
    And the society "Computer Science Society" should have 1 budget entry
    And the available balance of "Computer Science Society" should be "100.00"

  Scenario: Approving the same claim twice never debits the budget twice
    Given an approved claim "Registration fee" for "200.00" by "alice@example.com"
    And I am signed in as "olivia@example.com"
    When I send a direct approval request for the claim "Registration fee"
    Then I should see "already been reviewed"
    And the society "Computer Science Society" should have 1 budget entry
    And the available balance of "Computer Science Society" should be "800.00"

  Scenario: An officer rejects a claim with a note
    Given a submitted claim "Team dinner" for "450.00" by "alice@example.com"
    And I am signed in as "olivia@example.com"
    When I reject the claim "Team dinner" with the note "Missing itemised receipt"
    Then I should see "Claim rejected."
    And the claim "Team dinner" should have status "REJECTED"
    And the claim "Team dinner" should have the decision note "Missing itemised receipt"
    And the society "Computer Science Society" should have 0 budget entries
    And the available balance of "Computer Science Society" should be "1,000.00"

  Scenario: A rejection without a note is refused
    Given a submitted claim "Snacks" for "60.00" by "alice@example.com"
    And I am signed in as "olivia@example.com"
    When I reject the claim "Snacks" with the note ""
    Then I should see "A rejection needs a decision note"
    And the claim "Snacks" should still have status "SUBMITTED"

  Scenario: A member cannot review a claim through a direct request
    Given a submitted claim "Bus fare" for "40.00" by "alice@example.com"
    And I am signed in as "alice@example.com"
    When I send a direct approval request for the claim "Bus fare"
    Then I should see "Only officers can review claims"
    And I should be denied access
    And the claim "Bus fare" should still have status "SUBMITTED"
    And the society "Computer Science Society" should have 0 budget entries

  Scenario: A member is not offered review controls
    Given a submitted claim "Bus fare" for "40.00" by "alice@example.com"
    And I am signed in as "alice@example.com"
    When I visit the claim page for "Bus fare"
    Then I should see "Awaiting an officer decision"
    And I should not see "Approve claim"
    And I should not see "Reject claim"
