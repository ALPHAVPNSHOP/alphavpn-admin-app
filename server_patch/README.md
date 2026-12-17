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


## Host monitoring bridge (test deployment only)

The Android server screen can now display real host metrics, Docker container
health, and the optional backup-verifier report. The feed is separate from the
admin Bearer token and uses HMAC-SHA256 with a timestamp. The ingest route only
stores the latest bounded JSON snapshot; it does not execute commands, inspect
payment records, or change backups.

### Data source

The bridge reads the existing Alpha Agent collector output. It supports both
known locations:
- /opt/alpha-agent/monitoring/data/snapshot.json
- /opt/alpha-agent/monitoring/snapshot.json

The optional backup report is read from:
- /opt/alpha-agent/monitoring/data/backup-status.json
- /opt/alpha-agent/monitoring/backup-status.json

Override paths with ALPHA_MONITORING_SNAPSHOT and ALPHA_BACKUP_STATUS_PATH.
The bridge forwards the existing snapshot fields without inventing host values.

### Safe test installation

1. Deploy this API v2 module to the isolated test backend only, following the
   test-copy sequence above. Do not copy it into /opt/alphavpn.
2. Confirm that GET /api/admin/mobile/v2/monitoring is available to an
   authenticated admin and returns status=not_configured before the bridge starts.
3. Copy host_monitor_push.py to
   /opt/alpha-agent/monitoring/host_monitor_push.py.
4. Create /etc/alpha-monitoring-bridge.env with mode 600 and root ownership.
   Generate a separate secret with `openssl rand -hex 32`. Set
   ALPHA_MONITORING_HMAC_SECRET to that value and set ALPHA_MONITORING_URL to
   the explicit HTTPS URL of the isolated test backend's
   /api/admin/mobile/v2/monitoring/ingest endpoint. The script refuses to run
   without an explicit HTTPS URL; it does not default to the production site.
5. Copy alpha-monitoring-bridge.service and
   alpha-monitoring-bridge.timer into /etc/systemd/system/, then run
   systemctl daemon-reload. Start the service once and inspect
   journalctl -u alpha-monitoring-bridge.service. Enable the timer only after
   the one-shot test succeeds.

The API requires ALPHA_MONITORING_HMAC_SECRET in the backend environment. Use
the exact same random secret as the host bridge, and keep it out of Git, logs,
the Android app, and chat. Restart only the isolated test backend after adding
the variable. The timestamp window is 90 seconds; snapshots older than 90
seconds are shown as stale. The feed accepts up to 256 KiB and at most 100
Docker containers.

Do not enable the timer against the production endpoint until the isolated
test has passed and a separate production deployment has been explicitly
approved. This repository change alone does not install or activate anything
on the VPS.


## mobile_admin_v3.py — паритет с веб-админкой

`mobile_admin_v3.py` добавляет в мобильный API то, что раньше было только в веб-панели:
тарифы (правка/сброс/удаление), триалы, возвраты и удаление заказов, данные Platega,
экспорт заказов в CSV, удаление клиента, пароль администратора, веб-сессии, 2FA,
сводку по экосистеме и агент (`plan`/`exec`).

Логика не дублируется: роутер вызывает существующие обработчики `admin.py`,
подменяя только зависимость авторизации на bearer-токен приложения.

Установка:

```bash
cp mobile_admin_v3.py /opt/alphavpn/backend/
# в docker-compose.yml рядом с другими модулями:
#   - ./backend/mobile_admin_v3.py:/app/mobile_admin_v3.py:ro
# в backend/main.py после app.include_router(mobile_admin_router):
#   from mobile_admin_v3 import router as mobile_admin_v3_router
#   app.include_router(mobile_admin_v3_router)
docker compose up -d backend
curl -s -o /dev/null -w "%{http_code}\n" http://127.0.0.1:8000/api/admin/mobile/v3/plans   # 401 = роутер на месте
```

На продакшене уже развёрнуто 17.12.2026 (бэкапы `backend/main.py.bak-mobile-v3-*`
и `docker-compose.yml.bak-mobile-v3-*`).
