# ADR 0004: Signed Booking-Intent Token for Payment Isolation

- **Status:** Accepted

## Context
`payment_service` cannot query `dacbook_core` to look up mentorship session prices due to database-per-service isolation. Accepting prices from the browser allows tampering, while synchronous HTTP callbacks couple service availability.

## Decision
When a mentee books a session, `core_service` snapshots `amountPaise` and returns a `5m` `RS256`-signed booking-intent JWT (`aud = payment_service`). `payment_service` verifies the signature before creating the Razorpay order and reconciles missed webhooks via scheduled polling.

## Consequences
- Price integrity is cryptographically guaranteed with zero cross-service runtime HTTP calls.
- Missed Razorpay webhooks are recovered idempotently by the reconciliation poller.
