# dacbook

An asynchronous, polyglot alumni and placement network for CDAC students and graduates across centres and cohorts.

## Overview

CDAC centres run across multiple cities and cohorts (February and August batches across PG-DAC, DBDA, DESD, DITISS, and allied programs). `dacbook` provides a verified peer and alumni platform focused on placement utility:

- **PRN and Proof Verification:** Newly registered accounts (`MEMBER`) submit cohort details and academic proof before unlocking the member directory, referral board, and messaging (`VERIFIED`).
- **Structured Interview Intelligence:** Interview posts capture company, role, rounds, difficulty, and outcome, enabling centre- and company-level filtering and summary statistics.
- **Eligibility-Matched Referrals:** Alumni publish openings with academic thresholds (10th, 12th, graduation percentages, target courses, and slot limits). Eligibility is evaluated server-side, and slot acceptance uses atomic conditional updates.
- **Mentorship Bookings:** Verified alumni offer 1:1 mock interview sessions backed by an isolated Razorpay payment service with webhook signature verification and periodic reconciliation.

---

## System Architecture

`dacbook` follows a **Monolith-First (`v1.0-monolith`) -> Polyglot Microservices (`v2.0-services`)** evolution path:

- **Tier 1 (`v1.0-monolith`):** `core_service` operates as a self-contained Java 21 / Spring Boot modular monolith with internal `LOCAL` verification/admin endpoints served through React (`/admin/*`).
- **Tier 2 (`v2.0-services`):** Governance and financial workflows extract into `.NET 10` (`admin_service`) and Java (`payment_service`) communicating asynchronously over **RabbitMQ** via the **Transactional Outbox** pattern.

```mermaid
flowchart TB
    WEB["React + TypeScript SPA<br/>web/ (:5173)<br/>Member Portal & /admin/*"]

    CORE["core_service (Modular Monolith)<br/>Java 21 / Spring Boot 3.5 (:8080)"]
    ADMIN["admin_service (Tier 2 Extraction)<br/>.NET 10 Web API (:5100)"]
    PAY["payment_service (Tier 2)<br/>Java 21 / Spring Boot 3.5 + Razorpay (:8081)"]

    DB_CORE[("MySQL 8.4: dacbook_core<br/>(core_user)")]
    DB_ADMIN[("MySQL 8.4: dacbook_admin<br/>(admin_user)")]
    DB_PAY[("MySQL 8.4: dacbook_payments<br/>(pay_user)")]
    REDIS[("Redis 7<br/>Rate Limits & Ban Cache (:6379)")]
    RMQ["RabbitMQ 3.13<br/>dacbook.events + dacbook.dlx (:5672)"]

    WEB --> CORE
    WEB --> ADMIN
    WEB --> PAY

    CORE --> DB_CORE
    CORE --> REDIS
    ADMIN --> DB_ADMIN
    PAY --> DB_PAY

    CORE <-->|"Outbox + JSON Events"| RMQ
    ADMIN <-->|"Outbox + Raw AMQP"| RMQ
    PAY -->|"Outbox: payment.completed"| RMQ
```

Detailed sequence diagrams and failure-mode behaviors are documented in [docs/architecture.md](docs/architecture.md).

---

## Repository Layout

| Directory | Stack | Port | Responsibility |
| :--- | :--- | :--- | :--- |
| `core_service/` | Java 21, Spring Boot 3.5+ | `8080` | Auth, profiles, directory, interview experiences, referrals, mentorship, chat |
| `admin_service/` | C#, .NET 10 Web API, EF Core | `5100` | Verification cases, content moderation, user bans, audit log |
| `admin_panel/` *(or React `/admin/*`)* | React `/admin/*` (or Blazor) | `5173` / `5200` | Governance UI for verification review, moderation, and audit logs |
| `payment_service/` | Java 21, Spring Boot 3.5+, Razorpay | `8081` | Order creation, HMAC-SHA256 webhook verification, reconciliation |
| `web/` | React, TypeScript, Vite, Tailwind | `5173` | Student/alumni portal and role-guarded `/admin/*` routes |
| `docker/` | SQL, Docker Compose | `3306`, `6379`, `5672` | Local MySQL 8.4, Redis 7, RabbitMQ 3.13 provisioning |
| `docs/` | Markdown, Mermaid, ADRs | — | Architecture, schema, event contracts, threat model, ADRs |

---

## Core Engineering Principles

1. **Database-per-Service via Grants:** `dacbook_core`, `dacbook_admin`, and `dacbook_payments` are isolated by separate MySQL user accounts (`core_user`, `admin_user`, `pay_user`). Services exchange data exclusively through versioned JSON events.
2. **Standalone Core Resilience:** `core_service` supports `verification.mode = LOCAL | EVENT`, keeping user registration, feeds, referrals, and directory operations functional even if auxiliary services are offline.
3. **Transactional Outbox and Idempotency:** State modifications and `outbox_messages` commit atomically in the same database transaction. Consumers use a `processed_events` ledger and natural unique keys (`request_id`, `razorpay_payment_id`) to handle redeliveries safely.
4. **Asymmetric Authentication and Memory Token Storage:** `core_service` signs `RS256` JWTs; satellite services verify with the public key only. Access tokens stay in React memory (`15m`), paired with `HttpOnly; SameSite=Strict` rotating refresh cookies.
5. **Payment Price Integrity:** Mentorship checkout uses a short-lived `core_service`-signed booking-intent JWT containing `amountPaise`, preventing client-side price tampering without synchronous cross-service HTTP calls.

---

## Delivery Roadmap (Tier-Based)

> **Current Status:** `Tier 0` (`v0.1-init`) architecture, cross-service contracts, and local Docker infrastructure baseline. Application service directories currently contain skeleton placeholders pending `Tier 1` implementation.

| Tier | Scope | Milestone Tag |
| :--- | :--- | :--- |
| **Tier 0** | Monorepo layout, Docker Compose, MySQL scoped grants, frozen contracts, architecture docs | `v0.1-init` |
| **Tier 1 (Monolith)** | RS256 auth + refresh rotation, CDAC profiles & directory, private proof uploads (`LOCAL` admin review), structured interview experiences & company stats, eligibility-matched referral board with atomic slot claims | `v1.0-monolith` |
| **Tier 2 (Services)** | `.NET 10` `admin_service` (`EVENT` verification mode, moderation queue, audit log, Redis ban sync), Java Razorpay `payment_service` (booking intent, HMAC webhooks, reconciliation poller), outbox pollers + DLQs | `v2.0-services` |
| **Tier 3 (Extensions)** | MySQL + STOMP direct and cohort-room chat, optional YARP gateway, optional Python FastAPI notification consumer, security scan artifacts | `v3.0-release` |

---

## Local Setup

### Prerequisites
- JDK 21 and Maven 3.9+ (or Maven Wrapper)
- .NET 10 SDK
- Node.js LTS (20+) and npm
- Docker Desktop
- Git

### Start Local Infrastructure

```bash
cp .env.example .env
docker compose up -d
docker compose ps
```

- **MySQL 8.4:** `localhost:3306` (`dacbook_core`, `dacbook_admin`, `dacbook_payments`)
- **Redis 7:** `localhost:6379`
- **RabbitMQ Management UI:** `http://localhost:15672`

---

## Documentation Index

- [Architecture & Sequence Flows](docs/architecture.md)
- [Database Schema & ER Diagrams](docs/database-schema.md)
- [Cross-Service JWT & Error Contracts](docs/contracts.md)
- [RabbitMQ Event Schemas](docs/events.md)
- [Security Controls & Threat Model](docs/security.md)
- [Git Branching & PR Workflow](docs/git-workflow.md)
- [Architecture Decision Records (ADRs)](docs/adr/)

