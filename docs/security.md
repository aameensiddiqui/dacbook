# Security Controls and Threat Model

## 1. Authentication & Session Model

| Control | Implementation |
| :--- | :--- |
| **Token Signing** | `RS256` asymmetric signing. Only `core_service` holds the private key; `admin_service` and `payment_service` verify using the public key only. |
| **Token Storage** | Short-lived access token (`15m`) kept in React state/memory; never persisted to `localStorage`. |
| **Refresh Rotation** | Opaque refresh token stored as a `SHA-256` hash in `dacbook_core.refresh_tokens`, delivered in an `HttpOnly; Secure; SameSite=Strict` cookie scoped to `/api/auth`. |
| **Password Hashing** | BCrypt (work factor `11`); login returns an identical `401` error for unknown emails and incorrect passwords to prevent account enumeration. |
| **Ban Revocation** | Bans update `users.status = BANNED` and populate Redis `banned:{userId}`. `JwtAuthFilter` and WebSocket `CONNECT` reject banned IDs immediately, falling back to MySQL if Redis misses. |

---

## 2. Application & Injection Controls

| Threat Vector | Mitigation |
| :--- | :--- |
| **SQL Injection** | Parameterized JPA/JPQL and EF Core queries throughout. Dynamic `ORDER BY` sort fields are mapped through a strict server-side allowlist; `LIKE` wildcards (`%`, `_`) are escaped. |
| **Stored XSS** | Post bodies are stored as raw Markdown and rendered via `react-markdown` with raw HTML disabled (no `dangerouslySetInnerHTML`). |
| **IDOR & Mass Assignment** | Endpoints bind dedicated DTOs (never entities) and derive actor identity solely from the verified JWT `sub` claim, with server-side ownership checks on all mutations. |
| **File Upload Abuse** | Magic-byte inspection (`JPG`, `PNG`, `PDF`), `2 MB` size limit, UUID filenames stored outside static web roots, and proof retrieval restricted to authenticated `ADMIN` endpoints with scheduled post-decision deletion. |
| **Profile Link Abuse** | Social/resume links enforce `https://` scheme validation and platform domain matching. |
| **Rate Limiting** | Redis atomic counters limit login attempts, post creation, and referral applications (`HTTP 429` when exceeded). |

---

## 3. Financial & Messaging Integrity

| Vector | Mitigation |
| :--- | :--- |
| **Payment Price Tampering** | `payment_service` accepts only `core_service`-signed booking-intent JWTs (`aud=payment_service`, `5m` expiry), never client-supplied prices. |
| **Webhook Spoofing & Replay** | Validates `X-Razorpay-Signature` against raw request bytes using constant-time `MessageDigest.isEqual`, enforces a `UNIQUE` index on `razorpay_payment_id`, and reconciles missed webhooks via scheduled polling. |
| **Dual-Write & Replay** | Transactional outbox (`outbox_messages`) + consumer `processed_events` table + dead-letter queues (`dacbook.dlx`). |
