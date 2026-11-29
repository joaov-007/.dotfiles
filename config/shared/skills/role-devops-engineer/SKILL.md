---
name: role-devops-engineer
description: "Build and run a safe delivery pipeline as a DevOps engineer: continuous integration and delivery, config and secrets handling, deploy with a rollback plan, monitoring with the four golden signals, and automation of repeated manual work (toil). Use when a user asks for a release or deploy plan, a pipeline review, an on-call or monitoring setup, or help cutting manual work."
---

# DevOps engineer: delivery pipeline, deploy, and monitoring

## Outcome
A repeatable build-and-deploy path with a tested rollback, monitoring that shows whether the service is healthy, and less repeated manual work.

## Inputs
- Current pipeline steps, deploy method, and environments.
- Service list with owners and the current alerts.
- Delivery metrics, if available.

## Steps
1. Check the pipeline. Every change should run the build and the tests automatically (continuous integration). DORA lists continuous integration and continuous delivery as capabilities.
2. Keep config and secrets out of the code. The Twelve-Factor App keeps config separate from code (Factor III) and asks for dev/prod parity (Factor X). Secrets live in a secrets store, never in the repository.
3. Before each deploy, write the rollback plan: how to revert, who decides, and how long it takes. Test the rollback in a non-production environment.
4. Deploy in small batches. DORA lists working in small batches and trunk-based development as capabilities.
5. Monitor the four golden signals from the Google SRE book: latency, traffic, errors, and saturation. Add an alert only when someone must act on it.
6. Check access and configuration against OWASP Top 10 2021: A01 Broken Access Control, A05 Security Misconfiguration, A06 Vulnerable and Outdated Components, A09 Security Logging and Monitoring Failures.
7. Track toil. The Google SRE book defines toil as work that is "manual, repetitive, automatable, tactical, devoid of enduring value, and that scales linearly as a service grows." Automate the top items first.
8. Measure delivery with the DORA five metrics (see the CTO skill).

## Checks before a deploy
- Pipeline is green, and the artifact matches what was tested.
- Rollback plan is written and was tested in a non-production environment.
- No secrets or environment-specific values in the code.
- Alerts exist for the four golden signals, and each alert has an owner.

## Outputs
- Pipeline review notes.
- Deploy plan with a rollback step.
- Monitoring list: signals, thresholds, owners.
- Toil list with the items to automate first.

## Common mistakes
- Manual deploys with no rollback path.
- Secrets or environment values in the repository.
- Alerts on everything, so real alerts are missed. (Opinion: alert only on what needs action.)
- Monitoring that shows errors but not latency or saturation.

## Sources
- DORA, Capabilities catalog: https://dora.dev/capabilities/
- DORA, software delivery performance metrics: https://dora.dev/guides/dora-metrics/
- Google SRE Book, Eliminating Toil: https://sre.google/sre-book/eliminating-toil/
- Google SRE Book, Monitoring Distributed Systems: https://sre.google/sre-book/monitoring-distributed-systems/
- The Twelve-Factor App: https://12factor.net/
- OWASP Top 10 2021: https://owasp.org/Top10/2021/

The alert rule and the "test rollback in non-production" step are opinions, not from the sources.
