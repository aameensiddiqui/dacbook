# Docker Infrastructure

Local infrastructure configuration for `dacbook`.

## Services Provisioned

| Container | Image | Ports | Purpose |
| :--- | :--- | :--- | :--- |
| `dacbook-mysql` | `mysql:8.4` | `3306` | Hosts `dacbook_core`, `dacbook_admin`, and `dacbook_payments` with scoped user grants |
| `dacbook-redis` | `redis:7-alpine` | `6379` | Rate-limit counters and active user ban denylist |
| `dacbook-rabbitmq` | `rabbitmq:3.13-management` | `5672`, `15672` | Topic exchange `dacbook.events` (with `dacbook.dlx`) and management console |

## Database Initialization

`mysql-init/01-create-databases.sql` executes automatically on first volume creation, provisioning three isolated databases and three least-privilege accounts (`core_user`, `admin_user`, `pay_user`).

If initialization needs to be re-run after changing `01-create-databases.sql`:

```bash
docker compose down -v
docker compose up -d
```
