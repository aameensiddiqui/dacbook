# Core Service

Primary user-facing backend planned as a **Modular Monolith** on **Java 21** and **Spring Boot 3.5+**.

> **Status:** Tier 0 skeleton placeholder. Application code and Flyway migrations are scheduled for Tier 1 (`v1.0-monolith`).

## Target Runtime Details

- **Port:** `8080`
- **Primary Store:** MySQL 8.4 (`dacbook_core` via `core_user`)
- **Cache / Ephemeral State:** Redis 7 (rate-limit counters, ban denylist)
- **Messaging:** RabbitMQ (`dacbook.events` topic exchange)
- **Schema Migrations:** Flyway (`src/main/resources/db/migration/`) with `spring.jpa.hibernate.ddl-auto: validate`

## Module Structure (`com.dacbook.coreservice`)

| Package | Responsibility |
| :--- | :--- |
| `auth/` | Registration, login, RS256 JWT signing, HttpOnly refresh token rotation, Redis ban check filter |
| `profile/` | CDAC profile management (`centre`, `course`, `batch_year`, `batch_month`, `STUDENT\|ALUMNI`), directory filtering |
| `verification/` | Private proof upload (magic-byte validation), `LOCAL` review mode and `EVENT` outbox publishing |
| `post/` | Interview experiences, company aggregate stats, resources, flat comments, FULLTEXT search |
| `referral/` | Referral postings, server-side eligibility checks, atomic conditional slot allocation |
| `mentorship/` | 1:1 mock interview session bookings, signed booking-intent JWTs, `payment.completed` consumer |
| `chat/` | *(Tier 3)* Relational 1:1 DMs and cohort rooms over STOMP `/ws` |
| `moderation/` | Content/user reporting, `moderation.action-taken` consumer, Redis ban synchronization |
| `common/` | `ApiError` handler, `OutboxMessage` poller, `ProcessedEvent` deduplication |
| `config/` | Spring Security, CORS, RabbitMQ, Redis, and Jackson configuration |

### Module Boundary Rule
Modules may invoke another module's `*Service` bean, never another module's `*Repository`.

## Build & Run (Once Initialized)

```bash
./mvnw clean test
./mvnw spring-boot:run
```
