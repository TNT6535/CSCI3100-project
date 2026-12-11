Feature: Manage society members
  As a society officer
  I want to add members, change their role and remove them
  So that the right people can submit and review claims

  Background:
    Given a society named "Computer Science Society" with a budget of "1,000.00"
    And a society named "Business Society" with a budget of "500.00"
    And an officer named "Olivia Officer" with email "olivia@example.com" in "Computer Science Society"
    And a member named "Alice Chan" with email "alice@example.com" in "Computer Science Society"
    And a user named "Carol Lee" with email "carol@example.com"

  Scenario: An officer adds an existing user to the society
    Given I am signed in as "olivia@example.com"
    When I visit the members page for "Computer Science Society"
    And I add the user "carol@example.com" as a "member"
    Then I should see "Carol Lee was added to the society."
    And "carol@example.com" should be a "member" of "Computer Science Society"

  Scenario: A user cannot be added twice
    Given I am signed in as "olivia@example.com"
    When I visit the members page for "Computer Science Society"
    And I add the user "alice@example.com" as a "member"
    Then I should see "Alice Chan is already a member of this society."

  Scenario: An unknown email is not added
    Given I am signed in as "olivia@example.com"
    When I visit the members page for "Computer Science Society"
    And I add the user "nobody@example.com" as a "member"
    Then I should see "No user with that email"
    And the society "Computer Science Society" should have 2 members

  Scenario: An officer promotes a member to officer
    Given I am signed in as "olivia@example.com"
    When I visit the members page for "Computer Science Society"
    And I change "alice@example.com" to "officer"
    Then I should see "Alice Chan is now an officer."
    And "alice@example.com" should be an "officer" of "Computer Science Society"

  Scenario: An officer removes another member
    Given I am signed in as "olivia@example.com"
    When I visit the members page for "Computer Science Society"
    And I remove "alice@example.com"
    Then I should see "Alice Chan was removed from the society."
    And "alice@example.com" should not be a member of "Computer Science Society"

  Scenario: An officer cannot change their own role
    Given I am signed in as "olivia@example.com"
    When I try to change my own role to "member"
    Then I should see "You cannot change your own role."
    And "olivia@example.com" should still be an "officer" of "Computer Science Society"

  Scenario: A member cannot manage the roster
    Given I am signed in as "alice@example.com"
    When I visit the members page for "Computer Science Society"
    Then I should be denied access
    And I should see "Only officers can view the member roster"

  Scenario: An officer of another society cannot manage this roster
    Given an officer named "Owen Officer" with email "owen@example.com" in "Business Society"
    And I am signed in as "owen@example.com"
    When I visit the members page for "Computer Science Society"
    Then I should be denied access
