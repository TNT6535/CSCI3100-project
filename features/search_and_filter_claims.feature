Feature: Search and filter claims
  As a society member or officer
  I want to search and filter the claims list
  So that I can quickly find the claims that need attention

  Background:
    Given a society named "Computer Science Society" with a budget of "1,000.00"
    And a member named "Alice Chan" with email "alice@example.com" in "Computer Science Society"
    And a member named "Ben Wong" with email "ben@example.com" in "Computer Science Society"
    And an officer named "Olivia Officer" with email "olivia@example.com" in "Computer Science Society"
    And a submitted claim "MTR fare" for "250.00" by "alice@example.com" in category "transportation"
    And a submitted claim "Team lunch" for "80.00" by "alice@example.com" in category "meals"
    And a submitted claim "Printer ink" for "300.00" by "ben@example.com" in category "supplies"
    And a rejected claim "Spare projector" for "900.00" by "ben@example.com" in category "equipment" with the note "Not budgeted"

  Scenario: An officer filters claims by status
    Given I am signed in as "olivia@example.com"
    When I visit the claims page for "Computer Science Society"
    And I filter claims by status "REJECTED"
    Then I should see "Spare projector"
    And I should not see "MTR fare"

  Scenario: An officer filters claims by category
    Given I am signed in as "olivia@example.com"
    When I visit the claims page for "Computer Science Society"
    And I filter claims by category "meals"
    Then I should see "Team lunch"
    And I should not see "MTR fare"

  Scenario: An officer filters claims by amount range
    Given I am signed in as "olivia@example.com"
    When I visit the claims page for "Computer Science Society"
    And I filter claims by amount from "200.00" to "400.00"
    Then I should see "MTR fare"
    And I should see "Printer ink"
    And I should not see "Team lunch"
    And I should not see "Spare projector"

  Scenario: An officer filters claims by claimant name
    Given I am signed in as "olivia@example.com"
    When I visit the claims page for "Computer Science Society"
    And I filter claims by claimant "Alice"
    Then I should see "MTR fare"
    And I should see "Team lunch"
    And I should not see "Printer ink"

  Scenario: An officer searches claim text
    Given I am signed in as "olivia@example.com"
    When I visit the claims page for "Computer Science Society"
    And I search claims for "printer"
    Then I should see "Printer ink"
    And I should not see "MTR fare"

  Scenario: A member's search never reveals another member's claims
    Given I am signed in as "alice@example.com"
    When I visit the claims page for "Computer Science Society"
    And I search claims for "printer"
    Then I should see "No claims match"
    And I should not see "Printer ink"
