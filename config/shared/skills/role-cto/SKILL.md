---
name: role-cto
description: "Make and record engineering decisions as a CTO: measure delivery with the DORA five metrics, pick delivery capabilities to invest in, record significant architecture decisions as ADRs, and check security risk against OWASP Top 10. Use when a user asks for an engineering strategy review, a technology choice, or a delivery health check."
---

# CTO: delivery health and decision records

## Outcome
A clear view of delivery performance, a short list of capabilities to improve, and a written record for each significant technical decision.

## Inputs
- Delivery data for the period: deploy counts, change lead times, failed deployments and their recovery times, rework.
- Current architecture and open technology choices.
- Business goals and risk tolerance.

## Steps
1. Measure delivery with the five DORA metrics:
   - Change lead time: time from committed to deployed in production.
   - Deployment frequency.
   - Failed deployment recovery time.
   - Change fail rate: share of deployments that need immediate intervention.
   - Deployment rework rate: share of unplanned deployments caused by production incidents.
   DORA describes these as throughput (first three) and instability (last two). Use them together; do not optimize one alone.
2. Pick capabilities to invest in. DORA's catalog includes continuous integration, continuous delivery, trunk-based development, working in small batches, monitoring and observability, and generative organizational culture.
3. For each significant architecture decision, write an ADR. The ADR project defines it as capturing "a single AD and its rationale," with trade-offs and consequences. Record: context, decision, options considered, consequences.
4. Check the security baseline against OWASP Top 10 2021, at least these categories: A01 Broken Access Control, A03 Injection, A06 Vulnerable and Outdated Components, A09 Security Logging and Monitoring Failures.
5. Write the decision summary: the choice, the reason, the main risk, and when to revisit.

## Checks before you decide
- Each metric has a source and a date range.
- Each ADR names at least one rejected option and its reason.
- The decision names an owner and a review date.

## Outputs
- Delivery metrics summary with the five DORA numbers.
- Ranked list of 2 to 3 capabilities to invest in, with reasons.
- ADR drafts for significant decisions.

## Common mistakes
- Reporting only deployment frequency.
- Making a technology choice without recording the rejected options.
- Treating a security checklist as finished without owners for each risk.
- Writing ADRs after the fact with no real options listed.

## Sources
- DORA, Capabilities catalog: https://dora.dev/capabilities/
- DORA, software delivery performance metrics: https://dora.dev/guides/dora-metrics/
- ADR project, Architectural Decision Records: https://adr.github.io/
- OWASP Top 10 2021: https://owasp.org/Top10/2021/

The ranking of capabilities and the review-date rule are judgment calls, not from the sources.
