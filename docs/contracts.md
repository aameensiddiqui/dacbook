# dacbook — Frozen Cross-Service Contracts (v1)

> **Rule:** Changes to frozen v1 contracts must be **additive only** (optional fields) and reviewed via PR by both maintainers.

---

## 1. Shared JWT Contract (RS256)

- **Signing Algorithm:** `RS256` (Core holds private key; Admin & Payment hold public key only).
- **Issuer (`iss`):** `dacbook-core`
- **Access Token Expiry:** `15 minutes` (stored in React memory only — **never `localStorage`**).
- **Refresh Token:** Opaque random token hashed (`SHA-256`) in `dacbook_core.refresh_tokens`, delivered in `HttpOnly; Secure; SameSite=Strict` cookie scoped to `/api/auth`.

### Standard Auth Claims
```json
{
  "iss": "dacbook-core",
  "sub": "42",
  "role": "VERIFIED",
  "claimedType": "ALUMNI",
  "prn": "240340120001",
  "iat": 1765000000,
  "exp": 1765000900
}
```
- **Role vs. Verification Separation:** `role` (`MEMBER | VERIFIED | ADMIN`) controls route access; `claimedType` (`STUDENT | ALUMNI`) + `status` (`ACTIVE | BANNED`) track persona & account standing.

---

## 2. Signed Booking-Intent Token (Payment Security)

Prevents client-side price tampering (`₹0.01` attack) without cross-service HTTP calls:
- **Issuer:** `dacbook-core`
- **Audience (`aud`):** `payment_service`
- **Expiry:** `5 minutes`
```json
{
  "iss": "dacbook-core",
  "aud": "payment_service",
  "sub": "42",
  "sessionId": 501,
  "mentorId": 18,
  "amountPaise": 19900,
  "exp": 1765000300
}
```

---

## 3. Standard API Error Response (All Services)

```json
{
  "timestamp": "2026-12-06T10:00:00Z",
  "status": 400,
  "error": "BAD_REQUEST",
  "message": "Clear, safe message with zero stack traces",
  "path": "/api/referrals/5/apply"
}
```

---

## 4. RabbitMQ Topology & Events (`dacbook.events`)

- **Exchange:** `dacbook.events` (Topic, Durable)
- **Dead-Letter Exchange:** `dacbook.dlx` (every consumer queue binds `<queue>.dlq`, `default-requeue-rejected: false`)
- **Format:** Raw UTF-8 `camelCase` JSON (no MassTransit/framework wrappers).
- **Idempotency Rule:** Every consumer maintains `processed_events(event_id PK)` in addition to natural unique keys.

| Routing Key | Producer -> Consumer | Queue | Idempotency Key |
| :--- | :--- | :--- | :--- |
| `verification.requested` | Core -> Admin | `admin.verification-requested` | `requestId` (UNIQUE) |
| `verification.decided` | Admin -> Core | `core.verification-decided` | `eventId` + `status == PENDING` |
| `report.created` | Core -> Admin | `admin.report-created` | `reportId` (UNIQUE) |
| `moderation.action-taken` | Admin -> Core | `core.moderation-actions` | `eventId` |
| `payment.completed` | Payment -> Core | `core.payment-completed` | `eventId` + `status == AWAITING_PAYMENT` |
| `notification.requested` *(Room left open — Optional Tier 3)* | Core/Admin/Payment -> Notification (Python) | `notification.requests` | `eventId` |
