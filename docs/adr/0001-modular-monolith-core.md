# ADR 0001: Modular Monolith Core with Targeted Polyglot Satellites

- **Status:** Accepted

## Context
Core user workflows (account creation, profile initialization, referral slot reservation, mentorship session booking) share strict ACID transactional boundaries. Conversely, platform governance (`admin_service`) and financial checkout (`payment_service`) serve distinct security boundaries and lifecycles.

## Decision
Keep user-facing domain modules (`auth`, `profile`, `verification`, `post`, `referral`, `mentorship`, `chat`, `moderation`) inside `core_service` (Java 21 / Spring Boot) as isolated packages communicating via `*Service` interfaces only. Extract only `admin_service` (.NET 10) and `payment_service` (Java 21 + Razorpay) as separate deployable services communicating via RabbitMQ.

## Consequences
- Core avoids distributed transaction overhead across tightly coupled social/placement entities.
- `core_service` remains operational (`LOCAL` verification fallback) if auxiliary services are unavailable.
- Polyglot integration is exercised cleanly through schema-neutral JSON events and `RS256` JWT validation.
