#!/usr/bin/env python3
from pathlib import Path

target = Path("/opt/alphavpn-admin-test/backend/mobile_admin.py")
if not target.is_file():
    raise SystemExit(f"Файл не найден: {target}")
src = target.read_text(encoding="utf-8")
marker = "# ALPHA_ADMIN_MOBILE_EXTENSIONS_V1"
if marker in src:
    print("Расширения уже установлены.")
    raise SystemExit(0)
required = ["router", "mobile_admin", "q", "audit", "client_ip", "Depends"]
missing = [name for name in required if name not in src]
if missing:
    raise SystemExit("Не найдены компоненты: " + ", ".join(missing))

extension = r"""

# ALPHA_ADMIN_MOBILE_EXTENSIONS_V1
import os as _avm_os
import time as _avm_time
import shutil as _avm_shutil
from fastapi import Request as _AVMRequest, HTTPException as _AVMHTTPException

_AVM_STARTED = _avm_time.time()

@router.get("/servers")
async def mobile_servers(admin=Depends(mobile_admin)):
    result = {"backend": {"ok": True, "uptime_s": int(_avm_time.time() - _AVM_STARTED)}}
    try:
        row = await q(
            "SELECT (SELECT COUNT(*) FROM orders) AS orders, "
            "(SELECT COUNT(*) FROM users) AS users, "
            "(SELECT COUNT(*) FROM support_tickets) AS tickets",
            one=True,
        )
        result["database"] = {"ok": True, **(row or {})}
    except Exception:
        result["database"] = {"ok": False}
    try:
        usage = _avm_shutil.disk_usage("/app/data")
        result["disk"] = {"free_gb": round(usage.free / 1_000_000_000, 2),
                          "total_gb": round(usage.total / 1_000_000_000, 2)}
    except Exception:
        result["disk"] = {"ok": False}
    try:
        rss_kb = 0
        with open("/proc/self/status", encoding="utf-8") as fh:
            for line in fh:
                if line.startswith("VmRSS:"):
                    rss_kb = int(line.split()[1])
                    break
        result["memory_mb"] = round(rss_kb / 1024, 1)
    except Exception:
        result["memory_mb"] = None
    try:
        with open("/proc/loadavg", encoding="utf-8") as fh:
            result["load_average"] = fh.read().strip().split()[:3]
    except Exception:
        result["load_average"] = None
    return result


@router.get("/notifications")
async def mobile_notifications(admin=Depends(mobile_admin)):
    env = _avm_os.environ
    return {
        "email": bool(env.get("SMTP_HOST") and env.get("SMTP_USER") and env.get("SMTP_PASSWORD")),
        "telegram": bool(env.get("ADMIN_TELEGRAM_BOT_TOKEN") and env.get("ADMIN_TELEGRAM_CHAT_ID")),
        "max_messenger": bool(env.get("MAX_NOTIFY_SECRET")),
        "push": False,
        "push_note": "Отдельная push-доставка в мобильное приложение не подключена.",
    }


@router.get("/settings")
async def mobile_settings(admin=Depends(mobile_admin)):
    env = _avm_os.environ
    return {
        "payments_platega": env.get("PLATEGA_ENABLED", "false").strip().lower() in ("1", "true", "yes", "on"),
        "remnawave_url_configured": bool(env.get("REMNAWAVE_URL")),
        "remnawave_token_configured": bool(env.get("REMNAWAVE_API_TOKEN")),
        "smtp_configured": bool(env.get("SMTP_HOST") and env.get("SMTP_USER") and env.get("SMTP_PASSWORD")),
        "telegram_configured": bool(env.get("ADMIN_TELEGRAM_BOT_TOKEN") and env.get("ADMIN_TELEGRAM_CHAT_ID")),
        "max_notify_configured": bool(env.get("MAX_NOTIFY_SECRET")),
        "mobile_api": True,
        "secrets_exposed": False,
    }


@router.get("/support/tickets")
async def mobile_support_tickets(status: str = "all", limit: int = 50, offset: int = 0,
                                 admin=Depends(mobile_admin)):
    limit = max(1, min(int(limit), 100))
    offset = max(0, int(offset))
    where, params = "", []
    if status != "all":
        if status not in ("open", "answered", "closed"):
            raise _AVMHTTPException(400, "Недопустимый статус")
        where = " WHERE status=?"
        params.append(status)
    total_row = await q("SELECT COUNT(*) AS n FROM support_tickets" + where, tuple(params), one=True)
    items = await q(
        "SELECT id,email,subject,status,created_at,updated_at FROM support_tickets" + where +
        " ORDER BY updated_at DESC LIMIT ? OFFSET ?", tuple(params + [limit, offset]))
    return {"total": int((total_row or {}).get("n", 0)), "items": items}


@router.get("/support/tickets/{ticket_id}")
async def mobile_support_ticket(ticket_id: str, admin=Depends(mobile_admin)):
    ticket = await q(
        "SELECT id,email,subject,status,created_at,updated_at FROM support_tickets WHERE id=?",
        (ticket_id,), one=True)
    if not ticket:
        raise _AVMHTTPException(404, "Обращение не найдено")
    messages = await q(
        "SELECT id,author,body,created_at FROM support_messages WHERE ticket_id=? ORDER BY id ASC",
        (ticket_id,))
    return {"ticket": ticket, "messages": messages}


@router.post("/support/tickets/{ticket_id}/reply")
async def mobile_support_reply(ticket_id: str, payload: dict, request: _AVMRequest,
                               admin=Depends(mobile_admin)):
    message = str(payload.get("message", "")).strip()
    if not message or len(message) > 4000:
        raise _AVMHTTPException(400, "Ответ должен содержать от 1 до 4000 символов")
    ticket = await q("SELECT id,status FROM support_tickets WHERE id=?", (ticket_id,), one=True)
    if not ticket:
        raise _AVMHTTPException(404, "Обращение не найдено")
    if ticket["status"] == "closed":
        raise _AVMHTTPException(409, "Обращение закрыто")
    stamp = now()
    await q("INSERT INTO support_messages(ticket_id,author,body,created_at) VALUES(?,?,?,?)",
            (ticket_id, "admin", message, stamp))
    await q("UPDATE support_tickets SET status='answered',updated_at=? WHERE id=?",
            (stamp, ticket_id))
    await audit(admin["username"], "mobile_support_reply", ticket_id, client_ip(request))
    return {"ok": True}


@router.post("/support/tickets/{ticket_id}/close")
async def mobile_support_close(ticket_id: str, request: _AVMRequest,
                               admin=Depends(mobile_admin)):
    ticket = await q("SELECT id,status FROM support_tickets WHERE id=?", (ticket_id,), one=True)
    if not ticket:
        raise _AVMHTTPException(404, "Обращение не найдено")
    if ticket["status"] != "closed":
        await q("UPDATE support_tickets SET status='closed',updated_at=? WHERE id=?",
                (now(), ticket_id))
        await audit(admin["username"], "mobile_support_close", ticket_id, client_ip(request))
    return {"ok": True}
"""
target.write_text(src + extension, encoding="utf-8")
print("Добавлены endpoints только в тестовую копию:", target)
