Feature: Organization isolation
  As the platform
  I want each society's members, claims and budgets to be separate
  So that no society can read or spend another society's budget

  Background:
    Given a society named "Computer Science Society" with a budget of "1,000.00"
    And a society named "Business Society" with a budget of "1,000.00"
    And a member named "Alice Chan" with email "alice@example.com" in "Computer Science Society"
    And a member named "Ben Wong" with email "ben@example.com" in "Business Society"
    And an officer named "Olivia Officer" with email "olivia@example.com" in "Computer Science Society"
    And an officer named "Owen Officer" with email "owen@example.com" in "Business Society"

  Scenario: A member cannot open another society's claim list
    Given I am signed in as "alice@example.com"
    When I visit the claims page for "Business Society"
    Then I should be denied access

  Scenario: A member cannot open another society's budget
    Given I am signed in as "alice@example.com"
    When I visit the budget page for "Business Society"
    Then I should be denied access

  Scenario: An officer cannot open a claim from another society
    Given a submitted claim "Biz lunch" for "50.00" by "ben@example.com"
    And I am signed in as "olivia@example.com"
    When I visit the claim page for "Biz lunch"
    Then I should be denied access

  Scenario: A society officer's claim list never shows another society's claims
    Given a submitted claim "CS printer paper" for "30.00" by "alice@example.com"
    And a submitted claim "Biz printer paper" for "40.00" by "ben@example.com"
    And I am signed in as "olivia@example.com"
    When I visit the claims page for "Computer Science Society"
    Then I should see "CS printer paper"
    And I should not see "Biz printer paper"

  Scenario: A user with no membership cannot reach any society
    Given a user named "Unaffiliated" with email "una@example.com"
    And I am signed in as "una@example.com"
    When I visit the claims page for "Computer Science Society"
    Then I should be denied access

  Scenario: A member only sees their own claims in the roster
    Given a submitted claim "Alice receipt" for "15.00" by "alice@example.com"
    And a submitted claim "Ben receipt" for "25.00" by "ben@example.com"
    And I am signed in as "alice@example.com"
    When I visit the claims page for "Computer Science Society"
    Then I should see "Alice receipt"
    And I should not see "Ben receipt"
