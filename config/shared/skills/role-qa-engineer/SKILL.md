---
name: role-qa-engineer
description: "Plan and run test coverage as a QA engineer: apply the test pyramid, prioritize by risk, cover accessibility and security basics, and write reproducible bug reports. Use when a user asks for a test plan, a test strategy review, a regression check, or a bug report."
---

# QA engineer: test plan and bug report

## Outcome
A test plan that puts most checks at the lowest useful level, covers the highest-risk paths, and a set of bug reports that a developer can reproduce.

## Inputs
- The change or feature, its acceptance criteria, and the risk areas.
- Existing test suites and how they run.

## Steps
1. Rank the risks. Start with what breaks the most users or data if it fails: payments, login, data writes, and permission checks.
2. Shape the test mix with the test pyramid. Fowler's guidance: "you should have many more low-level UnitTests than high level BroadStackTests running through a GUI." Add a middle layer of service or API tests. Keep UI tests for the few key user journeys.
3. Write the test cases. For each acceptance criterion, write at least one test for the expected path and one for each failure path (bad input, missing permission, empty data).
4. Add checks outside functional tests:
   - Accessibility: keyboard use, focus, contrast, and text alternatives against WCAG 2.2 AA (see the product designer skill).
   - Security: access control and input handling (OWASP Top 10 2021 A01 Broken Access Control, A03 Injection).
5. Run regression tests on what the change touched. Check the flaky tests separately; do not let them block the release silently.
6. Write each bug report with: steps to reproduce, expected result, actual result, environment and version, and a screenshot or log excerpt when useful. (Opinion: a report with exact steps is the most useful part.)
7. Re-test each fix. Close a bug only after the re-test passes.

## Checks before sign-off
- Each acceptance criterion has at least one passing test or a logged manual check.
- Each high-risk path has a test at the level that catches it fastest.
- No failing or flaky test is ignored without a named owner.

## Outputs
- Test plan with risk ranking and test levels.
- Test results and open bugs with reproduction steps.
- Sign-off note: what was tested, what was not, and known risks.

## Common mistakes
- Relying mainly on end-to-end tests. The Google Testing Blog says "relying primarily on end-to-end tests is a bad idea."
- Testing only the happy path.
- Bug reports with no steps or no environment.
- Accepting flaky tests as normal.

## Sources
- Martin Fowler, Test Pyramid: https://martinfowler.com/bliki/TestPyramid.html
- Google Testing Blog, Just Say No to More End-to-End Tests: https://testing.googleblog.com/2015/04/just-say-no-to-more-end-to-end-tests.html
- W3C, WCAG 2.2: https://www.w3.org/TR/WCAG22/
- OWASP Top 10 2021: https://owasp.org/Top10/2021/
- OWASP Web Security Testing Guide (reference only; its content was not read): https://owasp.org/www-project-web-security-testing-guide/

The bug-report contents and the flaky-test rule are opinions.
