# Git Branching and Pull Request Workflow

## 1. Repository Structure & Branching

- `master` holds runnable, reviewed code only, and `development` serves as the integration branch. Do not push unfinished work directly to `master`.
- Create a short-lived feature branch off `development` per GitHub Issue using `<type>/<issue-id>-<short-slug>`:
  - `feat/12-core-auth-register`
  - `fix/18-admin-jwt-issuer`
  - `docs/4-event-contracts`

---

## 2. Commit Convention

Use Conventional Commits scoped to the component directory:

```text
<type>(<scope>): <imperative summary>
```

| Scope | Target Path | Example |
| :--- | :--- | :--- |
| `infra` | `docker-compose.yml`, `docker/` | `chore(infra): add mysql grant isolation script` |
| `docs` | `README.md`, `docs/` | `docs(contracts): define verification event schema` |
| `core` | `core_service/` | `feat(core): add Flyway user migration and BCrypt encoder` |
| `admin` | `admin_service/` | `feat(admin): add verification requested RabbitMQ worker` |
| `payment` | `payment_service/` | `feat(payment): verify Razorpay webhook HMAC signature` |
| `web` | `web/` | `feat(web): implement in-memory auth context and refresh interceptor` |

Commit small, verified slices (for example: migration + entity, service + unit test, controller + integration test) rather than large multi-feature commits.

---

## 3. Pull Request Checklist

Every PR requires review and approval from the other team member before merging:

- [ ] Linked to an open GitHub Issue (`Closes #<id>`).
- [ ] Compiles and passes existing unit/integration tests.
- [ ] Database schema changes use Flyway (`core_service` / `payment_service`) or EF Core migrations (`admin_service`).
- [ ] No secrets, `.env` files, or credentials included.
- [ ] Changes affecting cross-service contracts update `docs/contracts.md` or `docs/events.md`.
