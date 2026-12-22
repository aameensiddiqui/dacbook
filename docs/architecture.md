# System Architecture

## 1. Design Goals

dacbook is structured as a **standalone modular monolith** (`core_service`) integrated with decoupled **governance** (`admin_service`) and **payment** (`payment_service`) services via asynchronous domain events.

- **Bounded Consistency:** Core user flows (registration + profile creation, referral slot claims, mentorship booking creation) execute within single-database ACID transactions inside `dacbook_core`.
- **Service Isolation:** Satellite services own dedicated schemas (`dacbook_admin`, `dacbook_payments`) enforced by separate MySQL user credentials and communicate exclusively through RabbitMQ JSON events.
- **Graceful Degradation:** Auxiliary service outages never block primary student/alumni operations.

---

## 2. Core Data Flows

### 2.1 Identity Verification (`Java <-> RabbitMQ <-> .NET`)

`core_service` supports `verification.mode = LOCAL | EVENT`. In `EVENT` mode, verification requests flow asynchronously to `admin_service`:

```mermaid
sequenceDiagram
    autonumber
    actor Member
    participant Web as React SPA
    participant Core as Core Service (Java)
    participant CoreDB as dacbook_core
    participant RMQ as RabbitMQ (dacbook.events)
    participant Admin as Admin Service (.NET)
    participant AdminDB as dacbook_admin
    actor Reviewer as Admin (/admin/*)

    Member->>Web: Upload ID Proof + PRN + Cohort Details
    Web->>Core: POST /api/verification (RS256 JWT)
    Core->>Core: Validate magic bytes (JPG/PNG/PDF <= 2MB)
    Core->>CoreDB: TX: Insert verification_requests + outbox_messages
    Core-->>Web: 201 Created (PENDING)

    Core->>RMQ: Outbox poller publishes verification.requested
    RMQ->>Admin: Deliver to admin.verification-requested
    Admin->>AdminDB: TX: Insert processed_events + verification_cases (UNIQUE request_id)
    Admin->>RMQ: BasicAck

    Reviewer->>Admin: Review proof & click Approve
    Admin->>AdminDB: TX: Update case + insert audit_logs + insert outbox_messages
    Admin->>RMQ: Outbox worker publishes verification.decided
    RMQ->>Core: Deliver to core.verification-decided
    Core->>CoreDB: TX: Insert processed_events + update request + set role = VERIFIED
```

### 2.2 Razorpay Mentorship Payment & Reconciliation

To prevent client-side price tampering without adding synchronous cross-service HTTP calls, `core_service` issues a short-lived signed booking-intent JWT containing `amountPaise`.

```mermaid
sequenceDiagram
    autonumber
    actor Mentee
    participant Core as Core Service (Java)
    participant Pay as Payment Service (Java)
    participant RZP as Razorpay Sandbox
    participant RMQ as RabbitMQ

    Mentee->>Core: POST /api/mentorships/book (mentorId, topic)
    Core-->>Mentee: 201 Created (sessionId, bookingIntentJwt, status=AWAITING_PAYMENT)
    Mentee->>Pay: POST /api/payments/orders (bookingIntentJwt)
    Pay->>Pay: Verify RS256 signature & aud=payment_service
    Pay->>RZP: Create Razorpay Order (amountPaise)
    RZP-->>Pay: razorpay_order_id
    Pay-->>Mentee: Return orderId + public keyId

    Mentee->>RZP: Complete test payment in Checkout Modal
    RZP->>Pay: POST /api/payments/webhook (X-Razorpay-Signature)
    Pay->>Pay: Constant-time HMAC-SHA256 on raw body + replay ledger check
    Pay->>Pay: TX: Mark order PAID + insert outbox_messages
    Pay->>RMQ: Publish payment.completed
    RMQ->>Core: Consume payment.completed -> Set session CONFIRMED
```

**Missed Webhook Recovery:** A scheduled reconciliation job in `payment_service` polls orders remaining in `CREATED` past their checkout window, queries Razorpay's order-payments API, and runs the same idempotent confirmation path if payment succeeded.

### 2.3 Moderation & Token Revocation

```mermaid
sequenceDiagram
    autonumber
    actor Reporter
    participant Core as Core Service (Java)
    participant RMQ as RabbitMQ
    participant Admin as Admin Service (.NET)
    participant Redis as Redis 7

    Reporter->>Core: POST /api/reports (targetType, targetId, reason)
    Core->>RMQ: Outbox publishes report.created (with target snapshot)
    RMQ->>Admin: Aggregate into moderation_cases
    Admin->>RMQ: Admin bans user -> Outbox publishes moderation.action-taken
    RMQ->>Core: Set users.status = BANNED in MySQL
    Core->>Redis: SET banned:{userId} true
    Note over Core,Redis: JwtAuthFilter rejects banned userId immediately (with DB fallback if Redis misses)
```

---

## 3. Degradation Behavior

| Component Down | Impact | Recovery Behavior |
| :--- | :--- | :--- |
| `admin_service` | Admin routes unavailable; student portal unaffected | Pending verifications wait in `outbox_messages` and durable RabbitMQ queues; processed idempotently on restart. `LOCAL` fallback remains available in Core if required. |
| `payment_service` | Mentorship checkout returns `503`; directory, posts, referrals, chat unaffected | Expired unpaid bookings transition to `EXPIRED`; late confirmations route to `REFUND_REQUIRED` for review. |
| `RabbitMQ` | Cross-service event delivery pauses | Local MySQL transactions commit normally; `outbox_messages` rows retry with backoff once broker recovers. |
| `Redis` | Rate limiting fails open (logged) | `JwtAuthFilter` falls back to checking `users.status` in MySQL so bans remain enforced. |
