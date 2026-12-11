Feature: Sign in and access the society dashboard
  As a society member or officer
  I want to sign in and only reach the societies I belong to
  So that private claims and budgets stay inside each society

  Background:
    Given a society named "Computer Science Society" with a budget of "1,000.00"
    And a member named "Alice Chan" with email "alice@example.com" in "Computer Science Society"
    And an officer named "Olivia Officer" with email "olivia@example.com" in "Computer Science Society"

  Scenario: A member signs in with valid credentials
    Given I am not signed in
    When I sign in as "alice@example.com" with password "password123"
    Then I should see "Signed in as Alice Chan"
    And I should see "Computer Science Society"

  Scenario: An invalid password is rejected
    Given I am not signed in
    When I sign in as "alice@example.com" with password "wrong-password"
    Then I should see "Invalid email or password"
    And I should be on the sign in page

  Scenario: A signed-in member stays signed in across pages
    Given I am signed in as "alice@example.com"
    When I visit the claims page for "Computer Science Society"
    Then I should see "Claims"
    And I should see "Signed in as Alice Chan"

  Scenario: A visitor who is not signed in is sent to the sign in page
    Given I am not signed in
    When I visit the claims page for "Computer Science Society"
    Then I should be on the sign in page
    And I should see "Please sign in to continue"

  Scenario: Signing out ends the session
    Given I am signed in as "alice@example.com"
    When I sign out
    Then I should be on the sign in page
    And I should see "Signed out."
