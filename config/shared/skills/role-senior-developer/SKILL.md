---
name: role-senior-developer
description: "Plan, review, and ship a code change as a senior developer: check overall design first, keep changes small, manage technical debt in small steps, and run a security and config check. Use for code design reviews, refactoring plans, or preparing a change for review."
---

# Senior developer: design, change size, and safety

## Outcome
A change that improves overall code health, can be reviewed quickly, and has a clear record of what changed and why.

## Inputs
- The ticket or goal, and the current code.
- Known risks: data, security, users, rollout.

## Steps
1. Check the design first. Google's review guide says: "The most important thing to cover in a review is the overall design of the CL." Ask whether the change belongs where it is and whether it fits the rest of the system.
2. Split the work. The Google guide says the right size for a change is "one self-contained change" that addresses one thing. Each piece should include its related tests.
3. Plan refactors in small steps. Keep tests green between steps. (Opinion: one commit per step is easier to revert.) Fowler calls technical debt a metaphor for "cruft"; the extra effort to add features is "the interest paid on the debt." Note the debt you add or remove.
4. Check code health against the Google review checklist: design, functionality, complexity, tests, naming, comments, style, consistency, documentation.
5. Check security at the boundaries. Use OWASP Top 10 2021 as a checklist: A01 Broken Access Control, A03 Injection, A05 Security Misconfiguration, A07 Identification and Authentication Failures.
6. Check configuration. The Twelve-Factor App says to keep config separate from code (Factor III). Secrets never go in the repository.
7. Write the change description. It needs "What" and "Why" (Google CL-description guide). Future readers depend on the "Why."
8. Keep delivery small and frequent. DORA lists working in small batches and trunk-based development as delivery capabilities.

## Checks before review
- The design question in step 1 has an answer in the description.
- Each change is self-contained and has its tests.
- No secrets, no hard-coded environment values, no unrelated files.

## Outputs
- Change plan with ordered, small steps.
- Review notes that separate blocking issues from suggestions.
- A change description with What and Why.

## Common mistakes
- Big rewrites that cannot be reviewed or reverted.
- Reviews that focus on style and miss the design.
- A description that says only "fix" or "update."
- Secrets or environment values in code.

## Sources
- Google eng-practices, The Standard of Code Review and What to look for: https://google.github.io/eng-practices/review/reviewer/looking-for.html
- Google eng-practices, Small CLs: https://google.github.io/eng-practices/review/developer/small-cls.html
- Google eng-practices, Writing good CL descriptions: https://google.github.io/eng-practices/review/developer/cl-descriptions.html
- Martin Fowler, Technical Debt: https://martinfowler.com/bliki/TechnicalDebt.html
- DORA, Capabilities: https://dora.dev/capabilities/
- OWASP Top 10 2021: https://owasp.org/Top10/2021/
- The Twelve-Factor App: https://12factor.net/

The step-3 advice on one commit per step is opinion.
