# Payment Service

Isolated financial service planned for Razorpay order creation, webhook verification, and payment reconciliation on **Java 21** and **Spring Boot 3.5+**.

> **Status:** Tier 0 skeleton placeholder. Service implementation is scheduled for Tier 2 (`v2.0-services`).

## Target Runtime Details

- **Port:** `8081`
- **Database:** MySQL 8.4 (`dacbook_payments` via `pay_user`)
- **Gateway Integration:** Razorpay Java SDK (Test Mode)
- **Messaging:** Publishes `payment.completed` to `dacbook.events` via transactional outbox

## Package Structure (`com.dacbook.paymentservice`)

| Package | Responsibility |
| :--- | :--- |
| `order/` | Verifies signed booking-intent JWT from `core_service`, creates Razorpay order in paise |
| `webhook/` | Constant-time `HMAC-SHA256` validation on raw request bytes (`X-Razorpay-Signature`) and replay guard |
| `outbox/` | Outbox poller publishing `payment.completed` and scheduled reconciliation poller for missed webhooks |
| `config/` | RS256 public-key JWT verification, Razorpay credentials, exception handling |

## Security Invariants

- Never accepts transaction amounts from client request bodies.
- Enforces a `UNIQUE` database index on `razorpay_payment_id` to prevent duplicate order confirmation.

## Build & Run (Once Initialized)

```bash
./mvnw clean test
./mvnw spring-boot:run
```
