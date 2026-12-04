# Payout method ownership fix — 2026-12-04

Owner confirmed that the real bank table is `payout_methods`. Android sends a Sanctum bearer token with GET /api/payout-methods and no user_id query. The deployment-baseline endpoint incorrectly required user_id and was public. The fix authenticates the route and queries only the token owner's payoutMethods relationship. No database changes or withdrawal execution changes. This branch is based on fix/admin-dashboard-db-timeout (be15305ac5d21967e8f9e7bdc05c383b74fc7aff), preserving deployment fixes; do not merge to main or deploy automatically.

Regression tests use an isolated SQLite in-memory contract fixture and real Sanctum bearer tokens; CI must pass before rollout. Live TiDB ownership and production deployment are not verified. Before any real withdrawal, validate server-side PIN and idempotency integration separately; this branch only corrects the bank-list endpoint.

Read-only live ownership check (no bank numbers or email in result):

```sql
SELECT u.id AS user_id, COUNT(p.id) AS bank_count
FROM users u LEFT JOIN payout_methods p ON p.user_id = u.id
GROUP BY u.id HAVING COUNT(p.id) > 0;
````
