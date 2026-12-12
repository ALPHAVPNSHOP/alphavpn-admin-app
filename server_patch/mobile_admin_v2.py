"""Additive mobile-admin API v2.

This module deliberately lives beside the existing mobile_admin router. It reuses
its bearer-token dependency and the existing admin DB/business services. No
production payment or restore code is changed.
"""
from __future__ import annotations

from typing import Optional
import hashlib
import hmac
import json
import os
import time
from fastapi import APIRouter, Body, Depends, Header, HTTPException, Request

from admin import q, ph, now, audit, client_ip
from mobile_admin import mobile_admin
from remnawave import remnawave
import subs as subs_service

router = APIRouter(prefix="/api/admin/mobile/v2", tags=["mobile-admin-v2"])


def _audit(admin: dict, action: str, detail: str = "", request: Optional[Request] = None):
    return audit(admin["username"], action, detail, client_ip(request) if request else "")


async def _ensure_support_schema():
    await q("""CREATE TABLE IF NOT EXISTS support_tickets(
        id TEXT PRIMARY KEY, user_id INTEGER, email TEXT, subject TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'open', token_hash TEXT,
        created_at TEXT NOT NULL, updated_at TEXT NOT NULL)""")
    await q("""CREATE TABLE IF NOT EXISTS support_messages(
        id INTEGER PRIMARY KEY AUTOINCREMENT, ticket_id TEXT NOT NULL,
        author TEXT NOT NULL, body TEXT NOT NULL, created_at TEXT NOT NULL)""")
    await q("CREATE INDEX IF NOT EXISTS idx_sup_msg_ticket ON support_messages(ticket_id)")


async def _ticket(tid: str):
    await _ensure_support_schema()
    row = await q("SELECT * FROM support_tickets WHERE id=?", (tid,), one=True)
    if not row:
        raise HTTPException(404, "Тикет не найден")
    return row


async def _sub_order(order_id: int):
    row = await q(
        """SELECT id, email, telegram, status, remnawave_username, expires_at,
                  subscription_url, short_uuid
           FROM orders WHERE id=?""",
        (order_id,), one=True,
    )
    if not row:
        raise HTTPException(404, "Заказ не найден")
    username = row.get("remnawave_username")
    if not username:
        raise HTTPException(409, "У заказа нет привязанной VPN-подписки")
    return row, username


@router.get("/support/tickets")
async def support_tickets(
    status: Optional[str] = None,
    q_: Optional[str] = None,
    limit: int = 50,
    offset: int = 0,
    admin=Depends(mobile_admin),
):
    await _ensure_support_schema()
    allowed = {"open", "answered", "closed"}
    if status and status not in allowed:
        raise HTTPException(422, "Недопустимый статус тикета")
    limit, offset = max(1, min(limit, 100)), max(0, offset)
    where, params = [], []
    if status:
        where.append("status=?")
        params.append(status)
    if q_:
        where.append("(id LIKE ? OR email LIKE ? OR subject LIKE ?)")
        params.extend([f"%{q_}%"] * 3)
    clause = " WHERE " + " AND ".join(where) if where else ""
    total = await q(f"SELECT COUNT(*) n FROM support_tickets{clause}", tuple(params), one=True)
    rows = await q(
        f"""SELECT id,user_id,email,subject,status,created_at,updated_at
            FROM support_tickets{clause}
            ORDER BY updated_at DESC LIMIT ? OFFSET ?""",
        tuple(params + [limit, offset]),
    )
    return {"total": total["n"], "items": rows}


@router.get("/support/tickets/{tid}")
async def support_ticket_detail(tid: str, admin=Depends(mobile_admin)):
    ticket = await _ticket(tid)
    messages = await q(
        "SELECT id,author,body,created_at FROM support_messages WHERE ticket_id=? ORDER BY id",
        (tid,),
    )
    return {"ticket": ticket, "messages": messages}


@router.post("/support/tickets/{tid}/reply")
async def support_ticket_reply(
    tid: str, request: Request, payload: dict = Body(...), admin=Depends(mobile_admin)
):
    await _ticket(tid)
    body = payload.get("message")
    if not isinstance(body, str) or not body.strip():
        raise HTTPException(422, "Введите текст ответа")
    body = body.strip()[:4000]
    ts = now()
    await q(
        "INSERT INTO support_messages(ticket_id,author,body,created_at) VALUES(?,?,?,?)",
        (tid, "admin", body, ts),
    )
    await q("UPDATE support_tickets SET status='answered',updated_at=? WHERE id=?", (ts, tid))
    await _audit(admin, "mobile_support_reply", tid, request)
    return {"ok": True}


@router.post("/support/tickets/{tid}/close")
async def support_ticket_close(tid: str, request: Request, admin=Depends(mobile_admin)):
    await _ticket(tid)
    await q("UPDATE support_tickets SET status='closed',updated_at=? WHERE id=?", (now(), tid))
    await _audit(admin, "mobile_support_close", tid, request)
    return {"ok": True}


@router.post("/support/tickets/{tid}/reopen")
async def support_ticket_reopen(tid: str, request: Request, admin=Depends(mobile_admin)):
    await _ticket(tid)
    await q("UPDATE support_tickets SET status='open',updated_at=? WHERE id=?", (now(), tid))
    await _audit(admin, "mobile_support_reopen", tid, request)
    return {"ok": True}


@router.get("/users")
async def users(
    q_: Optional[str] = None,
    limit: int = 40,
    offset: int = 0,
    admin=Depends(mobile_admin),
):
    limit, offset = max(1, min(limit, 100)), max(0, offset)
    where, params = [], []
    if q_:
        where.append("""(email LIKE ? OR CAST(id AS TEXT) LIKE ?
                        OR EXISTS (SELECT 1 FROM orders o
                                   WHERE o.user_id=users.id AND o.telegram LIKE ?))""")
        params.extend([f"%{q_}%", f"%{q_}%", f"%{q_}%"])
    clause = " WHERE " + " AND ".join(where) if where else ""
    total = await q(f"SELECT COUNT(*) n FROM users{clause}", tuple(params), one=True)
    rows = await q(
        f"""SELECT id,email,email_verified,created_at,
                   (SELECT COUNT(*) FROM orders o WHERE o.user_id=users.id) orders_count,
                   (SELECT telegram FROM orders o WHERE o.user_id=users.id
                    AND telegram IS NOT NULL AND telegram<>'' ORDER BY created_at DESC LIMIT 1) telegram
            FROM users{clause} ORDER BY id DESC LIMIT ? OFFSET ?""",
        tuple(params + [limit, offset]),
    )
    return {"total": total["n"], "items": rows}


@router.get("/users/{uid}")
async def user_detail(uid: int, admin=Depends(mobile_admin)):
    user = await q(
        "SELECT id,email,email_verified,created_at FROM users WHERE id=?",
        (uid,), one=True,
    )
    if not user:
        raise HTTPException(404, "Пользователь не найден")
    counts = await q(
        """SELECT COUNT(*) orders_count,
                  COALESCE(SUM(status='paid'),0) paid_orders,
                  COALESCE(SUM(CASE WHEN status='paid' THEN amount ELSE 0 END),0) paid_total
           FROM orders WHERE user_id=?""",
        (uid,), one=True,
    )
    return {"user": user, "stats": counts}


@router.get("/users/{uid}/orders")
async def user_orders(uid: int, limit: int = 50, offset: int = 0, admin=Depends(mobile_admin)):
    exists = await q("SELECT id FROM users WHERE id=?", (uid,), one=True)
    if not exists:
        raise HTTPException(404, "Пользователь не найден")
    limit, offset = max(1, min(limit, 100)), max(0, offset)
    total = await q("SELECT COUNT(*) n FROM orders WHERE user_id=?", (uid,), one=True)
    rows = await q(
        """SELECT id,plan_id,plan_name_snapshot,amount,status,payment_provider,
                  payment_transaction_id,created_at,paid_at,expires_at,
                  remnawave_username,provisioning_status,refund_status
           FROM orders WHERE user_id=? ORDER BY created_at DESC LIMIT ? OFFSET ?""",
        (uid, limit, offset),
    )
    return {"total": total["n"], "items": rows}


@router.post("/users/{uid}/verify")
async def user_verify(uid: int, request: Request, admin=Depends(mobile_admin)):
    user = await q("SELECT id,email_verified FROM users WHERE id=?", (uid,), one=True)
    if not user:
        raise HTTPException(404, "Пользователь не найден")
    await q("UPDATE users SET email_verified=1 WHERE id=?", (uid,))
    await _audit(admin, "mobile_user_verify", str(uid), request)
    return {"ok": True}


@router.post("/users/{uid}/password")
async def user_password(
    uid: int, request: Request, payload: dict = Body(...), admin=Depends(mobile_admin)
):
    password = payload.get("password")
    if not isinstance(password, str) or len(password) < 10 or len(password) > 128:
        raise HTTPException(422, "Пароль должен содержать от 10 до 128 символов")
    user = await q("SELECT id FROM users WHERE id=?", (uid,), one=True)
    if not user:
        raise HTTPException(404, "Пользователь не найден")
    await q("UPDATE users SET password_hash=? WHERE id=?", (ph.hash(password), uid))
    await q("DELETE FROM sessions WHERE user_id=?", (uid,))
    await _audit(admin, "mobile_user_password_reset", str(uid), request)
    return {"ok": True, "sessions_revoked": True}


@router.get("/orders/{order_id}")
async def order_detail(order_id: int, admin=Depends(mobile_admin)):
    row = await q(
        """SELECT id,user_id,plan_id,plan_name_snapshot,amount,status,email,telegram,
                  payment_provider,payment_transaction_id,payment_method,
                  payment_status,provisioning_status,provisioning_updated_at,
                  refund_status,refund_revocation_status,refund_revocation_updated_at,
                  created_at,paid_at,expires_at,remnawave_username,subscription_url,short_uuid
           FROM orders WHERE id=?""",
        (order_id,), one=True,
    )
    if not row:
        raise HTTPException(404, "Заказ не найден")
    return {"order": row}


@router.get("/subscriptions")
async def subscriptions(
    q_: Optional[str] = None,
    status: Optional[str] = None,
    limit: int = 40,
    offset: int = 0,
    admin=Depends(mobile_admin),
):
    limit, offset = max(1, min(limit, 100)), max(0, offset)
    where = ["remnawave_username IS NOT NULL", "remnawave_username<>''"]
    params = []
    if status:
        where.append("status=?")
        params.append(status)
    if q_:
        where.append("(CAST(id AS TEXT) LIKE ? OR email LIKE ? OR telegram LIKE ? OR remnawave_username LIKE ?)")
        params.extend([f"%{q_}%"] * 4)
    clause = " WHERE " + " AND ".join(where)
    total = await q(f"SELECT COUNT(*) n FROM orders{clause}", tuple(params), one=True)
    rows = await q(
        f"""SELECT id,plan_id,plan_name_snapshot,email,telegram,status,
                   remnawave_username,expires_at,created_at,subscription_url,short_uuid
            FROM orders{clause} ORDER BY created_at DESC LIMIT ? OFFSET ?""",
        tuple(params + [limit, offset]),
    )
    return {"total": total["n"], "items": rows}


@router.post("/subscriptions/{order_id}/extend")
async def subscription_extend(
    order_id: int, request: Request, payload: dict = Body(...), admin=Depends(mobile_admin)
):
    days = payload.get("days")
    if not isinstance(days, int) or isinstance(days, bool) or days < 1 or days > 3650:
        raise HTTPException(422, "Количество дней должно быть от 1 до 3650")
    row, username = await _sub_order(order_id)
    try:
        result = await subs_service.extend(username, days)
        data = result.get("response", result) if isinstance(result, dict) else {}
        expire_at = data.get("expireAt") if isinstance(data, dict) else None
        if expire_at:
            await q("UPDATE orders SET expires_at=? WHERE id=?", (expire_at, order_id))
    except Exception as exc:
        raise HTTPException(502, f"Remnawave: {str(exc)[:300]}")
    await _audit(admin, "mobile_subscription_extend", f"{order_id};days={days}", request)
    return {"ok": True, "result": result}


@router.post("/subscriptions/{order_id}/reset-traffic")
async def subscription_reset_traffic(order_id: int, request: Request, admin=Depends(mobile_admin)):
    row, username = await _sub_order(order_id)
    try:
        result = await subs_service.reset_traffic(username)
    except Exception as exc:
        raise HTTPException(502, f"Remnawave: {str(exc)[:300]}")
    await _audit(admin, "mobile_subscription_reset_traffic", str(order_id), request)
    return {"ok": True, "result": result}


@router.post("/subscriptions/{order_id}/revoke")
async def subscription_revoke(order_id: int, request: Request, admin=Depends(mobile_admin)):
    row, username = await _sub_order(order_id)
    try:
        result = await subs_service.revoke(username)
    except Exception as exc:
        raise HTTPException(502, f"Remnawave: {str(exc)[:300]}")
    await _audit(admin, "mobile_subscription_revoke", str(order_id), request)
    return {"ok": True, "result": result}


@router.post("/subscriptions/{order_id}/status")
async def subscription_status(
    order_id: int, request: Request, payload: dict = Body(...), admin=Depends(mobile_admin)
):
    status = payload.get("status")
    if status not in {"ACTIVE", "DISABLED"}:
        raise HTTPException(422, "Допустимы только ACTIVE и DISABLED")
    row, username = await _sub_order(order_id)
    try:
        result = await subs_service.set_status(username, status)
    except Exception as exc:
        raise HTTPException(502, f"Remnawave: {str(exc)[:300]}")
    await _audit(admin, "mobile_subscription_status", f"{order_id};{status}", request)
    return {"ok": True, "result": result}


@router.post("/subscriptions/{order_id}/limits")
async def subscription_limits(
    order_id: int, request: Request, payload: dict = Body(...), admin=Depends(mobile_admin)
):
    devices = payload.get("devices")
    traffic_gb = payload.get("traffic_gb")
    if not isinstance(devices, int) or isinstance(devices, bool) or not 0 <= devices <= 100:
        raise HTTPException(422, "Лимит устройств: 0–100")
    if not isinstance(traffic_gb, int) or isinstance(traffic_gb, bool) or not 0 <= traffic_gb <= 100000:
        raise HTTPException(422, "Лимит трафика: 0–100000 ГБ")
    row, username = await _sub_order(order_id)
    try:
        result = await subs_service.set_limits(username, devices, traffic_gb)
    except Exception as exc:
        raise HTTPException(502, f"Remnawave: {str(exc)[:300]}")
    await _audit(admin, "mobile_subscription_limits", f"{order_id};devices={devices};traffic_gb={traffic_gb}", request)
    return {"ok": True, "result": result}


@router.get("/servers")
async def servers(admin=Depends(mobile_admin)):
    try:
        online = await remnawave.health()
    except Exception:
        online = False
    return {
        "remnawave": {"status": "online" if online else "offline"},
        "mobile_api": {"status": "online"},
    }


@router.get("/notifications")
async def notifications(admin=Depends(mobile_admin)):
    expiring = await q(
        """SELECT id,email,remnawave_username,expires_at
           FROM orders
           WHERE remnawave_username IS NOT NULL AND remnawave_username<>''
             AND expires_at IS NOT NULL
             AND datetime(expires_at) >= datetime('now')
             AND datetime(expires_at) <= datetime('now','+3 days')
           ORDER BY expires_at LIMIT 50"""
    )
    expired = await q(
        """SELECT id,email,remnawave_username,expires_at
           FROM orders
           WHERE remnawave_username IS NOT NULL AND remnawave_username<>''
             AND expires_at IS NOT NULL AND datetime(expires_at) < datetime('now')
           ORDER BY expires_at DESC LIMIT 50"""
    )
    pending = await q(
        """SELECT id,email,amount,created_at
           FROM orders WHERE status='pending'
             AND datetime(created_at) <= datetime('now','-30 minutes')
           ORDER BY created_at LIMIT 50"""
    )
    items = []
    items.extend({"type": "expiring", **dict(x)} for x in expiring)
    items.extend({"type": "expired", **dict(x)} for x in expired)
    items.extend({"type": "payment_pending", **dict(x)} for x in pending)
    return {"total": len(items), "items": items}


@router.get("/settings")
async def settings(admin=Depends(mobile_admin)):
    # There is no verified persistent settings store in the current backend.
    # Return explicit read-only metadata rather than exposing environment secrets.
    return {
        "mode": "read_only",
        "editable": [],
        "message": "Изменяемые системные настройки в мобильной панели отключены: хранилище настроек не подтверждено.",
    }


@router.get("/analytics")
async def analytics(days: int = 30, admin=Depends(mobile_admin)):
    """Read-only sales and registration analytics; revenue is gross paid turnover."""
    if days not in {7, 30, 90, 365}:
        raise HTTPException(422, "Допустимый период: 7, 30, 90 или 365 дней")

    async def summary(start_days: int, end_days: int):
        bounds = (f"-{start_days} days", f"-{end_days} days")
        paid = await q(
            """SELECT COUNT(*) AS paid_orders,
                      COALESCE(SUM(CAST(amount AS REAL)),0) AS revenue,
                      COALESCE(AVG(CAST(amount AS REAL)),0) AS average_check
               FROM orders
               WHERE status='paid'
                 AND date(COALESCE(paid_at,created_at)) >= date('now',?)
                 AND date(COALESCE(paid_at,created_at)) < date('now',?)""",
            bounds, one=True,
        )
        users = await q(
            """SELECT COUNT(*) AS registrations FROM users
               WHERE date(created_at) >= date('now',?)
                 AND date(created_at) < date('now',?)""",
            bounds, one=True,
        )
        return {
            "paid_orders": paid["paid_orders"],
            "revenue": paid["revenue"],
            "average_check": paid["average_check"],
            "registrations": users["registrations"],
        }

    current = await summary(days, "0 days")
    previous = await summary(days * 2, f"-{days} days")
    revenue_by_day = await q(
        """SELECT date(COALESCE(paid_at,created_at)) AS day,
                  COUNT(*) AS orders,
                  COALESCE(SUM(CAST(amount AS REAL)),0) AS revenue
           FROM orders
           WHERE status='paid' AND date(COALESCE(paid_at,created_at)) >= date('now',?)
             AND date(COALESCE(paid_at,created_at)) < date('now')
           GROUP BY date(COALESCE(paid_at,created_at)) ORDER BY day""",
        (f"-{days} days",),
    )
    registrations_by_day = await q(
        """SELECT date(created_at) AS day, COUNT(*) AS registrations
           FROM users WHERE date(created_at) >= date('now',?)
             AND date(created_at) < date('now')
           GROUP BY date(created_at) ORDER BY day""",
        (f"-{days} days",),
    )
    top_plans = await q(
        """SELECT COALESCE(NULLIF(plan_name_snapshot,''),plan_id,'Без названия') AS plan,
                  COUNT(*) AS orders,
                  COALESCE(SUM(CAST(amount AS REAL)),0) AS revenue
           FROM orders
           WHERE status='paid' AND date(COALESCE(paid_at,created_at)) >= date('now',?)
             AND date(COALESCE(paid_at,created_at)) < date('now')
           GROUP BY COALESCE(NULLIF(plan_name_snapshot,''),plan_id,'Без названия')
           ORDER BY orders DESC LIMIT 10""",
        (f"-{days} days",),
    )
    return {
        "days": days,
        "revenue_basis": "gross_paid_orders",
        "current": current,
        "previous": previous,
        "revenue_by_day": revenue_by_day,
        "registrations_by_day": registrations_by_day,
        "top_plans": top_plans,
    }




async def _ensure_monitoring_schema():
    await q("""CREATE TABLE IF NOT EXISTS mobile_host_monitoring(
        id INTEGER PRIMARY KEY CHECK(id=1),
        received_at TEXT NOT NULL,
        received_at_epoch REAL NOT NULL,
        payload_json TEXT NOT NULL
    )""")


async def _latest_monitoring():
    await _ensure_monitoring_schema()
    row = await q(
        "SELECT received_at,received_at_epoch,payload_json FROM mobile_host_monitoring WHERE id=1",
        one=True,
    )
    if not row:
        return {"status": "not_configured", "message": "Данные host-monitor ещё не поступали."}
    age = max(0, int(time.time() - float(row["received_at_epoch"])))
    status = "online" if age <= 90 else "stale"
    try:
        payload = json.loads(row["payload_json"])
    except (TypeError, ValueError):
        return {"status": "error", "message": "Последний снимок мониторинга повреждён.", "received_at": row["received_at"]}
    return {
        "status": status,
        "received_at": row["received_at"],
        "age_seconds": age,
        "snapshot": payload.get("snapshot") if isinstance(payload, dict) else None,
        "backup": payload.get("backup") if isinstance(payload, dict) else None,
    }


@router.post("/monitoring/ingest")
async def monitoring_ingest(
    request: Request,
    timestamp: Optional[str] = Header(None, alias="X-Alpha-Monitoring-Timestamp"),
    signature: Optional[str] = Header(None, alias="X-Alpha-Monitoring-Signature"),
):
    """Authenticated host-agent feed. HMAC-SHA256; no admin bearer token or shell access."""
    secret = os.getenv("ALPHA_MONITORING_HMAC_SECRET", "")
    if len(secret) < 32:
        raise HTTPException(503, "Host monitoring feed is not configured")
    if not timestamp or not timestamp.isascii() or not timestamp.isdecimal() or not signature:
        raise HTTPException(401, "Missing monitoring signature")
    try:
        sent_at = int(timestamp)
    except ValueError:
        raise HTTPException(401, "Invalid monitoring timestamp")
    if abs(time.time() - sent_at) > 90:
        raise HTTPException(401, "Monitoring signature expired")
    raw_buffer = bytearray()
    async for chunk in request.stream():
        if len(raw_buffer) + len(chunk) > 256 * 1024:
            raise HTTPException(413, "Monitoring payload too large")
        raw_buffer.extend(chunk)
    raw = bytes(raw_buffer)
    expected = hmac.new(
        secret.encode("utf-8"),
        timestamp.encode("ascii") + b"." + raw,
        hashlib.sha256,
    ).hexdigest()
    if not hmac.compare_digest(expected, signature.lower()):
        raise HTTPException(401, "Invalid monitoring signature")
    try:
        payload = json.loads(raw)
    except (UnicodeDecodeError, ValueError):
        raise HTTPException(400, "Invalid JSON payload")
    snapshot = payload.get("snapshot") if isinstance(payload, dict) else None
    if not isinstance(snapshot, dict) or not isinstance(snapshot.get("host"), dict):
        raise HTTPException(422, "Snapshot host metrics are missing")
    docker = snapshot.get("docker")
    if not isinstance(docker, dict) or not isinstance(docker.get("containers", []), list):
        raise HTTPException(422, "Snapshot Docker metrics are invalid")
    if len(docker.get("containers", [])) > 100:
        raise HTTPException(422, "Too many Docker containers")
    await _ensure_monitoring_schema()
    await q(
        """INSERT INTO mobile_host_monitoring(id,received_at,received_at_epoch,payload_json)
           VALUES(1,?,?,?)
           ON CONFLICT(id) DO UPDATE SET
             received_at=excluded.received_at,
             received_at_epoch=excluded.received_at_epoch,
             payload_json=excluded.payload_json""",
        (now(), time.time(), json.dumps(payload, ensure_ascii=False, separators=(",", ":"))),
    )
    return {"ok": True, "received_at": now()}


@router.get("/monitoring")
async def monitoring_status(admin=Depends(mobile_admin)):
    return await _latest_monitoring()


@router.get("/diagnostics")
async def diagnostics(admin=Depends(mobile_admin)):
    """Safe read-only checks plus the latest authenticated host-agent snapshot."""
    checks = {}
    try:
        db = await q("SELECT 1 AS ok", one=True)
        checks["database"] = {"status": "online" if db and db.get("ok") == 1 else "unknown"}
    except Exception as exc:
        checks["database"] = {"status": "error", "detail": str(exc)[:160]}
    try:
        healthy = await remnawave.health()
        checks["remnawave"] = {"status": "online" if healthy else "offline"}
    except Exception as exc:
        checks["remnawave"] = {"status": "error", "detail": str(exc)[:160]}
    try:
        users_count = await q("SELECT COUNT(*) AS n FROM users", one=True)
        orders_count = await q("SELECT COUNT(*) AS n FROM orders", one=True)
        checks["core_tables"] = {
            "status": "online",
            "users": users_count["n"],
            "orders": orders_count["n"],
        }
    except Exception as exc:
        checks["core_tables"] = {"status": "error", "detail": str(exc)[:160]}
    monitor = await _latest_monitoring()
    snapshot = monitor.get("snapshot") if isinstance(monitor.get("snapshot"), dict) else {}
    backup = monitor.get("backup") if isinstance(monitor.get("backup"), dict) else None
    return {
        "checks": checks,
        "host_metrics": {
            "status": monitor.get("status", "not_available"),
            "message": (
                f"Последнее обновление: {monitor.get('age_seconds')} сек. назад"
                if monitor.get("status") in {"online", "stale"}
                else monitor.get("message", "Данные host-monitor недоступны.")
            ),
            "snapshot": snapshot,
        },
        "backup_integrity": {
            "status": "reported" if backup is not None else "not_checked",
            "message": "Статус передан host-side verifier." if backup is not None
                       else "Данные проверки резервных копий не переданы.",
            "data": backup,
        },
        "checked_at": now(),
    }


@router.get("/reconciliation")
async def reconciliation(limit: int = 50, admin=Depends(mobile_admin)):
    """Read-only payment/provisioning anomaly list; never changes orders or payments."""
    limit = max(1, min(limit, 100))
    rows = await q(
        """SELECT id,email,amount,status,payment_transaction_id,payment_status,
                  provisioning_status,created_at,paid_at,remnawave_username
           FROM orders
           WHERE status='paid' AND (remnawave_username IS NULL OR remnawave_username='')
           ORDER BY paid_at DESC,created_at DESC LIMIT ?""",
        (limit,),
    )
    return {"total": len(rows), "items": rows}
