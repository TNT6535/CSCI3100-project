Feature: Revise a rejected claim
  As a claimant
  I want to correct a rejected claim and resubmit it
  So that it can be reviewed again with the right amount and receipt

  Background:
    Given a society named "Computer Science Society" with a budget of "1,000.00"
    And a member named "Alice Chan" with email "alice@example.com" in "Computer Science Society"
    And a member named "Ben Wong" with email "ben@example.com" in "Computer Science Society"
    And an officer named "Olivia Officer" with email "olivia@example.com" in "Computer Science Society"

  Scenario: A rejected claim is revised into a new claim
    Given a rejected claim "Team dinner" for "450.00" by "alice@example.com" with the note "Missing itemised receipt"
    And I am signed in as "alice@example.com"
    When I revise the claim "Team dinner" with:
      | amount  | 300.00               |
      | receipt | itemised-receipt.pdf |
    Then I should see "Claim revised and resubmitted."
    And the latest claim "Team dinner" should have status "REVISED"
    And the latest claim "Team dinner" should have revision number 2
    And the original claim "Team dinner" should still have status "REJECTED"
    And the latest claim "Team dinner" should be a revision of the original claim "Team dinner"
    And the latest claim "Team dinner" should have amount "300.00"
    And the latest claim "Team dinner" should have receipt "itemised-receipt.pdf"

  Scenario: The revised claim can be approved afterwards
    Given a rejected claim "Team dinner" for "450.00" by "alice@example.com" with the note "Missing itemised receipt"
    And I am signed in as "alice@example.com"
    When I revise the claim "Team dinner" with:
      | amount  | 300.00               |
      | receipt | itemised-receipt.pdf |
    Then I sign out
    And I sign in as "olivia@example.com"
    When I approve the claim "Team dinner"
    Then I should see "Claim approved."
    And the latest claim "Team dinner" should have status "APPROVED"
    And the available balance of "Computer Science Society" should be "700.00"

  Scenario: A second revision keeps the history chain
    Given a rejected claim "Team dinner" for "450.00" by "alice@example.com" with the note "Missing itemised receipt"
    And I am signed in as "alice@example.com"
    When I revise the claim "Team dinner" with:
      | amount  | 300.00               |
      | receipt | itemised-receipt.pdf |
    Then I sign out
    And I sign in as "olivia@example.com"
    When I reject the claim "Team dinner" with the note "Still not itemised"
    Then I sign out
    And I sign in as "alice@example.com"
    When I revise the claim "Team dinner" with:
      | amount  | 280.00                    |
      | receipt | itemised-receipt-v2.pdf   |
    Then the latest claim "Team dinner" should have revision number 3
    And the latest claim "Team dinner" should have status "REVISED"

  Scenario: An approved claim cannot be edited
    Given an approved claim "Paid invoice" for "200.00" by "alice@example.com"
    And I am signed in as "alice@example.com"
    When I try to edit the claim "Paid invoice" with:
      | amount | 150.00 |
    Then I should see "Approved claims cannot be edited"
    And the claim "Paid invoice" should still have amount "200.00"

  Scenario: An approved claim cannot be revised
    Given an approved claim "Paid invoice" for "200.00" by "alice@example.com"
    And I am signed in as "alice@example.com"
    When I try to revise the claim "Paid invoice" with:
      | amount | 150.00 |
    Then I should see "Approved claims cannot be revised"
    And the claim "Paid invoice" should still have amount "200.00"

  Scenario: A submitted claim can still be corrected by its claimant
    Given a submitted claim "Taxi fare" for "120.00" by "alice@example.com"
    And I am signed in as "alice@example.com"
    When I edit the claim "Taxi fare" with:
      | amount | 110.00 |
    Then I should see "Claim updated."
    And the claim "Taxi fare" should have amount "110.00"
    And the claim "Taxi fare" should still have status "SUBMITTED"

  Scenario: Another member cannot revise a claim that is not theirs
    Given a rejected claim "Team dinner" for "450.00" by "alice@example.com" with the note "Missing itemised receipt"
    And I am signed in as "ben@example.com"
    When I visit the claim page for "Team dinner"
    Then I should be denied access
