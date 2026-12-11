Feature: Platform administration
  As a platform administrator
  I want to create societies, create users and assign memberships
  So that every student society is set up with the right people and budget

  Background:
    Given a society named "Computer Science Society" with a budget of "1,000.00"
    And an officer named "Olivia Officer" with email "olivia@example.com" in "Computer Science Society"
    And a member named "Alice Chan" with email "alice@example.com" in "Computer Science Society"
    And a platform administrator named "Ada Admin" with email "admin@example.com"

  Scenario: An administrator creates a society
    Given I am signed in as "admin@example.com"
    When I visit the admin dashboard
    And I create a society named "Engineering Society" with a budget of "750.00"
    Then I should see "Engineering Society was created."
    And the society "Engineering Society" should have a budget of "750.00"

  Scenario: An administrator adds a user to a society as an officer
    Given a user named "Carol Lee" with email "carol@example.com"
    And I am signed in as "admin@example.com"
    When I visit the admin dashboard
    And I add the user "carol@example.com" to "Computer Science Society" as a "officer"
    Then I should see "Carol Lee was added to Computer Science Society."
    And "carol@example.com" should be an "officer" of "Computer Science Society"

  Scenario: An administrator raises the budget of a society
    Given I am signed in as "admin@example.com"
    When I visit the admin dashboard
    And I edit the budget of "Computer Science Society" to "1,200.00"
    Then I should see "Computer Science Society was updated."
    And the society "Computer Science Society" should have a budget of "1,200.00"

  Scenario: The budget cannot fall below approved spending
    Given an approved claim "Venue deposit" for "300.00" by "alice@example.com"
    And I am signed in as "admin@example.com"
    When I visit the admin dashboard
    And I edit the budget of "Computer Science Society" to "200.00"
    Then I should see "Budget cannot be less than the amount already approved"
    And the society "Computer Science Society" should have a budget of "1,000.00"

  Scenario: An administrator creates a user account
    Given I am signed in as "admin@example.com"
    When I visit the new user page
    And I create a user named "Dan Ho" with email "dan@example.com"
    Then I should see "Dan Ho was created."
    And a user "dan@example.com" should exist

  Scenario: An administrator cannot remove the last officer of a society
    Given I am signed in as "admin@example.com"
    When I visit the admin dashboard
    And I remove "olivia@example.com" from "Computer Science Society"
    Then I should see "The society needs at least one officer."
    And "olivia@example.com" should still be an "officer" of "Computer Science Society"

  Scenario: A normal member cannot reach the admin area
    Given I am signed in as "alice@example.com"
    When I visit the admin dashboard
    Then I should be denied access
    And I should see "Platform administrators only"
