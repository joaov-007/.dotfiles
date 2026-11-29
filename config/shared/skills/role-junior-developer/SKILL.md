---
name: role-junior-developer
description: "Take a small coding task from ticket to reviewable change as a junior developer: keep the change small, write tests, write a clear change description, self-review, and handle review comments. Use when a user asks for help preparing or reviewing a small change, or asks how to write a good change description."
---

# Junior developer: small change, clear description, review

## Outcome
A small, self-contained change with tests, a description that a reviewer and a future reader can use, and a record of how review comments were handled.

## Inputs
- The ticket or bug report, with the expected behavior.
- The code area and how to run the tests.

## Steps
1. Restate the task in one sentence. If it is unclear, ask one specific question before you code.
2. Keep the change small. Google's guide says the right size is "one self-contained change" that addresses "just one thing." If the task is bigger, propose a split first.
3. Write tests with the change. The Google small-change guide says a change "should include related test code."
4. Run the tests and the linter before you ask for review.
5. Self-review the diff. Check for unrelated edits, debug output, leftover files, and secrets.
6. Write the change description in two parts:
   - What: a summary of the change, readable without opening the diff.
   - Why: the reason for the change and any decisions that are not in the code.
   (Google's CL-description guide: a description is "a public record of change" that future developers search.)
7. Respond to each review comment: fix it, or explain why not and ask. Mark resolved comments only after you have made the change or agreed.
8. If you are stuck for more than a reasonable time, say what you tried and ask for help. (Opinion: a short written summary of what you tried saves the reviewer time.)

## Checks before you ask for review
- The diff does only what the description says.
- Tests pass, and the new behavior has a test.
- No secrets, no unrelated files, no debug code.

## Outputs
- A small change with tests.
- A change description with What and Why.
- A short reply to each review comment.

## Common mistakes
- A large change that mixes several fixes or a refactor with a feature.
- A description that says only "fix bug."
- Committing generated files or local config.
- Ignoring a review comment without a reply.

## Sources
- Google eng-practices, Small CLs: https://google.github.io/eng-practices/review/developer/small-cls.html
- Google eng-practices, Writing good CL descriptions: https://google.github.io/eng-practices/review/developer/cl-descriptions.html
- Google eng-practices, The Standard of Code Review: https://google.github.io/eng-practices/review/reviewer/standard.html

The self-review list in step 5 and the "ask for help" advice in step 8 are opinions, not from these sources.
