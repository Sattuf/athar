# ADR-0007: No accounts, no analytics in phase 1

Status: Accepted · 2026-12

## Context
Primary users include children. Collecting data creates legal duties (COPPA, GDPR-K) and erodes trust.

## Decision
Local profiles only. No analytics/ads SDKs. No network from kids' screens. Parent features behind a parental gate. Optional future sync needs its own ADR and a privacy review.

## Consequences
+ Simple, trustworthy, compliant by design.
− No usage metrics; we rely on user testing and opt-in feedback via GitHub.
