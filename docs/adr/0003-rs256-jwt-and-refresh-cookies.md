# ADR 0003: Asymmetric RS256 JWTs and In-Memory Token Storage

- **Status:** Accepted

## Context
Sharing a symmetric `HS256` secret across Java and .NET services allows any downstream verifier to forge tokens. Storing access tokens in browser `localStorage` exposes credentials to XSS payloads.

## Decision
`core_service` signs short-lived (`15m`) access tokens using an `RS256` private key; `admin_service` and `payment_service` hold only the public key. The React client stores access tokens strictly in memory, backed by a rotating `HttpOnly; Secure; SameSite=Strict` refresh cookie scoped to `/api/auth`.

## Consequences
- Compromising a downstream verifier cannot compromise token issuance.
- Eliminates XSS token theft from `localStorage`.
- Requires a silent `/api/auth/refresh` bootstrap call on page reload.
