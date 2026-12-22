# ADR 0002: Consolidate Persistence on MySQL 8.4 and Redis 7

- **Status:** Accepted

## Context
Early drafts included MongoDB for real-time chat alongside MySQL for core domain data and Redis for ephemeral state.

## Decision
Store chat conversations, memberships, and messages in MySQL 8.4 (`conversations`, `conversation_members`, `messages` indexed on `(conversation_id, id)` with keyset pagination) and use Redis 7 exclusively for rate-limiting and active ban enforcement.

## Consequences
- Eliminates cross-database consistency bugs between user blocks/bans in MySQL and message persistence.
- Reduces operational overhead, memory footprint, and query-injection surface area while meeting expected concurrency cleanly.
- If message write volume later exceeds single-primary SQL capacity, the `chat/` module boundary permits migrating `messages` to a dedicated store without altering REST/STOMP contracts.
