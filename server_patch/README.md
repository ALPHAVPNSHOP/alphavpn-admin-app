# Mobile Admin API v2 — test deployment

This is an additive backend extension for the AlphaVPN admin Android app.
It does not modify payment processing, Platega callbacks, restore operations,
the production database, or the production VPS.

## Files

- Copy mobile_admin_v2.py into the backend application's module directory
  (the same directory that contains main.py, admin.py, and mobile_admin.py).
- Keep the existing mobile_admin.py unchanged. The new router reuses its
  Bearer-token dependency.
- Register the new router in main.py immediately after the existing
  mobile-admin router registration:

```python
from mobile_admin_v2 import router as mobile_admin_v2_router
app.include_router(mobile_admin_v2_router)
```

The existing Compose build context is ./backend; ensure the new module is
inside that directory before rebuilding. Do not copy it into the production
checkout.

## Test-copy deployment sequence

Run only from the test checkout /opt/alphavpn-hardening-test. First copy
mobile_admin_v2.py into its backend/ directory, then:

```bash
cd /opt/alphavpn-hardening-test
cp -a backend/main.py "backend/main.py.before-mobile-v2-$(date +%Y%m%d-%H%M%S)"
python3 - <<'PY'
from pathlib import Path
p = Path("backend/main.py")
s = p.read_text()
marker = "app.include_router(mobile_admin_router)"
addition = (
    marker
    + "\nfrom mobile_admin_v2 import router as mobile_admin_v2_router"
    + "\napp.include_router(mobile_admin_v2_router)"
)
if "app.include_router(mobile_admin_v2_router)" not in s:
    if marker not in s:
        raise SystemExit("ОШИБКА: не найден ожидаемый mobile_admin_router marker; main.py не изменён")
    p.write_text(s.replace(marker, addition, 1))
print("OK: router v2 зарегистрирован")
PY
python3 -m py_compile backend/mobile_admin_v2.py backend/main.py
docker compose config -q
docker compose build backend
docker compose up -d backend
```

If any check fails, stop and inspect the error; do not run this against
/opt/alphavpn. The backup of main.py is created before editing.

## API v2 routes

All routes require the existing mobile Bearer token:

- GET /api/admin/mobile/v2/support/tickets
- GET /api/admin/mobile/v2/support/tickets/{id}
- POST /api/admin/mobile/v2/support/tickets/{id}/reply
- POST /api/admin/mobile/v2/support/tickets/{id}/close
- GET /api/admin/mobile/v2/orders/{order_id}
- GET /api/admin/mobile/v2/users/{id}
- GET /api/admin/mobile/v2/users/{id}/orders
- POST /api/admin/mobile/v2/users/{id}/verify
- POST /api/admin/mobile/v2/users/{id}/password
- GET /api/admin/mobile/v2/subscriptions
- POST /api/admin/mobile/v2/subscriptions/{order_id}/extend
- POST /api/admin/mobile/v2/subscriptions/{order_id}/reset-traffic
- POST /api/admin/mobile/v2/subscriptions/{order_id}/revoke
- POST /api/admin/mobile/v2/subscriptions/{order_id}/status
- POST /api/admin/mobile/v2/subscriptions/{order_id}/limits
- GET /api/admin/mobile/v2/servers
- GET /api/admin/mobile/v2/notifications
- GET /api/admin/mobile/v2/settings (explicitly read-only)

Mutating operations are audited. User password reset revokes the user's existing
sessions. Subscription actions call the existing Remnawave service module.
There is intentionally no mobile refund, payment mutation, shell execution,
or database/server restore endpoint in this extension.


## Extended analytics and diagnostics

The v2 extension also provides read-only reporting:

- GET /api/admin/mobile/v2/analytics?days=7|30|90|365 — gross paid turnover, paid orders, average check, registrations, daily series, top plans, and comparison with the immediately preceding period. Revenue is gross paid-order turnover; this is not net profit and does not subtract refunds or operating costs.
- GET /api/admin/mobile/v2/diagnostics — database query check, core-table counts, Remnawave health, and explicit unavailable states for host metrics and backup integrity.
- GET /api/admin/mobile/v2/reconciliation — paid orders that have no linked Remnawave username; read-only anomaly detection.

Host CPU/RAM/disk, Docker state, and backup integrity are intentionally not guessed from inside the API container. They require a separate host-side monitoring agent and authenticated data feed. These endpoints never run shell commands or modify payment/order records.
