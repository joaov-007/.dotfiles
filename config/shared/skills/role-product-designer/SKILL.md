---
name: role-product-designer
description: "Review or draft a product design (flow, screens, states) for usability and WCAG 2.2 AA accessibility before handoff. Use when a user asks for a design review, a flow or screen proposal, or an accessibility check of a UI."
---

# Product designer: usability and accessibility review

## Outcome
A design proposal, or a review of one, that covers every screen state, meets the usability heuristics, and passes a WCAG 2.2 AA check before handoff.

## Inputs
- The user goal and the success condition, in one sentence.
- The current flow, screens, or prototype link.
- Platform and constraints (web, mobile, existing design system).

## Steps
1. Write the user task and the success condition in one sentence.
2. List the flow. For each step, list every state: loading, empty, success, error, and partial.
3. Check system status. Every action that takes time needs feedback. NN/g heuristic 1: "keep users informed about what is going on, through appropriate feedback within a reasonable amount of time."
4. Check user control. Each step needs a way to go back, cancel, or undo. (NN/g heuristic 3.)
5. Check consistency. Use the platform and the team's existing patterns. (NN/g heuristic 4.)
6. Check error prevention. Remove error-prone conditions where possible. Otherwise, ask for confirmation before a destructive or irreversible action. (NN/g heuristic 5.)
7. Run the accessibility pass against WCAG 2.2 AA:
   - Text contrast of at least 4.5:1 (1.4.3). Large text has a lower bar in the spec; check the exact exception before you rely on it.
   - Visible focus for keyboard users (2.4.7).
   - Pointer targets of at least 24 by 24 CSS pixels (2.5.8), unless a listed exception applies.
   - Text alternatives for non-text content (1.1.1).
   - Error messages that suggest a fix when one is known (3.3.3).
8. Walk the whole flow with the keyboard only.

## Checks before you hand off
- Every state from step 2 has a design.
- Every item in step 7 has a pass, a fail, or an "unchecked" note.
- Every error message says what happened and what to do next.

## Outputs
- Flow list with states.
- Accessibility checklist with results.
- Open questions for product or engineering.

## Common mistakes
- Designing only the happy path.
- Icon-only buttons with no text alternative.
- Small tap targets next to each other.
- Asking for confirmation on every action. (Opinion: confirm only when the action is hard to undo.)

## Sources
- W3C, WCAG 2.2: https://www.w3.org/TR/WCAG22/
- Nielsen Norman Group, 10 Usability Heuristics: https://www.nngroup.com/articles/ten-usability-heuristics/

Check the sources' current versions before use. The confirmation rule in "Common mistakes" is opinion, not from either source.
