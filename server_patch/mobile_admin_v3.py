"""Mobile admin API v3: brings the Android admin app to web-admin parity.

The web panel (/api/admin) already implements plans, trials, refunds, order
editing, exports, admin security and the ecosystem summary. Those handlers are
plain coroutine functions, so this router reuses them instead of duplicating
business logic: the only difference is the authentication dependency, which is
the bearer token issued to the Android app.

Deployment: copy next to main.py and register after the existing routers.

    from mobile_admin_v3 import router as mobile_admin_v3_router
    app.include_router(mobile_admin_v3_router)

Nothing here touches payments, callbacks, Remnawave provisioning or the schema.
"""

from __future__ import annotations

from typing import Optional

from fastapi import APIRouter, Body, Depends, Request

import admin
from mobile_admin import mobile_admin

router = APIRouter(prefix="/api/admin/mobile/v3", tags=["mobile-admin-v3"])


# --- plans -----------------------------------------------------------------

@router.get("/plans")
async def plans(who=Depends(mobile_admin)):
    return await admin.plans_list(admin=who)


@router.patch("/plans/{pid}")
async def plan_save(pid: str, request: Request, payload: dict = Body(...), who=Depends(mobile_admin)):
    return await admin.plans_save(pid, request, payload=payload, admin=who)


@router.delete("/plans/{pid}")
async def plan_delete(pid: str, request: Request, who=Depends(mobile_admin)):
    return await admin.plans_delete(pid, request, admin=who)


@router.post("/plans/{pid}/reset")
async def plan_reset(pid: str, request: Request, who=Depends(mobile_admin)):
    return await admin.plans_reset(pid, request, admin=who)


# --- trials ----------------------------------------------------------------

@router.get("/trials")
async def trials(who=Depends(mobile_admin)):
    return await admin.trials_list(admin=who)


# --- orders ----------------------------------------------------------------

@router.get("/orders/export")
async def orders_export(
    status: Optional[str] = None,
    q_: Optional[str] = None,
    dfrom: Optional[str] = None,
    dto: Optional[str] = None,
    who=Depends(mobile_admin),
):
    return await admin.orders_export(status=status, q_=q_, dfrom=dfrom, dto=dto, admin=who)


@router.patch("/orders/{oid}")
async def order_patch(oid: str, request: Request, payload: dict = Body(...), who=Depends(mobile_admin)):
    return await admin.order_patch(oid, request, payload=payload, admin=who)


@router.post("/orders/{oid}/refund")
async def order_refund(oid: str, request: Request, who=Depends(mobile_admin)):
    return await admin.order_refund(oid, request, admin=who)


@router.get("/orders/{oid}/platega")
async def order_platega(oid: str, who=Depends(mobile_admin)):
    return await admin.order_platega(oid, admin=who)


@router.delete("/orders/{oid}")
async def order_delete(oid: str, request: Request, who=Depends(mobile_admin)):
    return await admin.order_del(oid, request, admin=who)


# --- users -----------------------------------------------------------------

@router.delete("/users/{uid}")
async def user_delete(uid: int, request: Request, who=Depends(mobile_admin)):
    return await admin.user_del(uid, request, admin=who)


# --- admin security --------------------------------------------------------

@router.get("/security/sessions")
async def sessions(request: Request, who=Depends(mobile_admin)):
    return await admin.sessions_list(request, admin=who)


@router.post("/security/logout-all")
async def logout_all(request: Request, who=Depends(mobile_admin)):
    return await admin.logout_all(request, admin=who)


@router.post("/security/password")
async def change_password(payload: dict = Body(...), who=Depends(mobile_admin)):
    return await admin.change_password(payload=payload, admin=who)


@router.get("/security/2fa")
async def totp_status(who=Depends(mobile_admin)):
    return await admin.totp_status(admin=who)


@router.post("/security/2fa/setup")
async def totp_setup(who=Depends(mobile_admin)):
    return await admin.totp_setup(admin=who)


@router.post("/security/2fa/enable")
async def totp_enable(payload: dict = Body(...), who=Depends(mobile_admin)):
    return await admin.totp_enable(payload=payload, admin=who)


@router.post("/security/2fa/disable")
async def totp_disable(payload: dict = Body(...), who=Depends(mobile_admin)):
    return await admin.totp_disable(payload=payload, admin=who)


# --- ecosystem and agent ---------------------------------------------------

@router.get("/ecosystem")
async def ecosystem(who=Depends(mobile_admin)):
    return await admin.ecosystem(admin=who)


@router.get("/agent/whoami")
async def agent_who(who=Depends(mobile_admin)):
    return await admin.ag_who(admin=who)


@router.post("/agent/plan")
async def agent_plan(request: Request, payload: dict = Body(...), who=Depends(mobile_admin)):
    return await admin.ag_plan(request, payload=payload, admin=who)


@router.post("/agent/exec")
async def agent_exec(request: Request, payload: dict = Body(...), who=Depends(mobile_admin)):
    return await admin.ag_exec(request, payload=payload, admin=who)


# --- operations: nodes, antifraud, client card -----------------------------


def _gb(value) -> float:
    try:
        return round(float(value or 0) / 1_000_000_000, 2)
    except (TypeError, ValueError):
        return 0.0


def _rows(raw) -> list[dict]:
    return [{k: row[k] for k in row.keys()} for row in raw or []]


@router.get("/nodes")
async def nodes(who=Depends(mobile_admin)):
    from remnawave import RemnawaveClient

    result: dict = {"nodes": [], "error": None}
    try:
        raw = await RemnawaveClient()._request("GET", "/api/nodes")
        items = raw.get("response") if isinstance(raw, dict) else raw
        for node in items or []:
            result["nodes"].append({
                "id": node.get("id"),
                "name": node.get("name"),
                "address": node.get("address"),
                "country": node.get("countryCode"),
                "connected": bool(node.get("isConnected")),
                "disabled": bool(node.get("isDisabled")),
                "used_gb": _gb(node.get("trafficUsedBytes")),
                "limit_gb": _gb(node.get("trafficLimitBytes")) or None,
                "changed_at": node.get("lastStatusChange"),
                "message": node.get("lastStatusMessage"),
            })
        result["nodes"].sort(key=lambda n: (not n["connected"], n["name"] or ""))
    except Exception as exc:
        result["error"] = str(exc)[:200]
    return result


_SIGNALS = (
    (
        "trials",
        "Повторные триалы с одного устройства",
        """SELECT install_hash AS key, COUNT(*) AS n, MIN(created_at) AS first_seen,
                  MAX(created_at) AS last_seen
           FROM guest_trials GROUP BY install_hash HAVING COUNT(*) > 1
           ORDER BY n DESC LIMIT 30""",
    ),
    (
        "access",
        "Один доступ на нескольких триалах",
        """SELECT access_hash AS key, COUNT(*) AS n, MIN(created_at) AS first_seen,
                  MAX(created_at) AS last_seen
           FROM guest_trials GROUP BY access_hash HAVING COUNT(*) > 1
           ORDER BY n DESC LIMIT 30""",
    ),
    (
        "promo",
        "Промокод использован сверх лимита",
        """SELECT code AS key, uses AS n, max_uses, owner
           FROM promo_codes WHERE max_uses > 0 AND uses > max_uses
           ORDER BY uses DESC LIMIT 30""",
    ),
    (
        "orders",
        "Один аккаунт панели на нескольких клиентах",
        """SELECT remnawave_username AS key, COUNT(DISTINCT user_id) AS n, COUNT(*) AS orders
           FROM orders WHERE remnawave_username IS NOT NULL AND user_id IS NOT NULL
           GROUP BY remnawave_username HAVING COUNT(DISTINCT user_id) > 1
           ORDER BY n DESC LIMIT 30""",
    ),
    (
        "burst",
        "Всплеск регистраций в один час",
        """SELECT substr(created_at, 1, 13) AS key, COUNT(*) AS n
           FROM users GROUP BY key HAVING COUNT(*) >= 3
           ORDER BY n DESC LIMIT 30""",
    ),
)


@router.get("/antifraud")
async def antifraud(who=Depends(mobile_admin)):
    signals = []
    for kind, title, sql in _SIGNALS:
        try:
            rows = _rows(await admin.q(sql))
        except Exception:
            continue
        if rows:
            signals.append({"kind": kind, "title": title, "items": rows})
    return {"signals": signals, "checked_at": admin.now()}


@router.get("/users/{uid}/card")
async def user_card(uid: int, who=Depends(mobile_admin)):
    from fastapi import HTTPException

    user = await admin.q(
        """SELECT id,email,email_verified,created_at,blocked,blocked_at,blocked_reason
           FROM users WHERE id=?""",
        (uid,), one=True,
    )
    if not user:
        raise HTTPException(404, "Клиент не найден")
    email = user["email"]
    stats = await admin.q(
        """SELECT COUNT(*) AS orders_total,
                  SUM(CASE WHEN status='paid' THEN 1 ELSE 0 END) AS paid_count,
                  SUM(CASE WHEN status='paid' THEN amount ELSE 0 END) AS paid_sum,
                  MAX(CASE WHEN status='paid' THEN paid_at END) AS last_paid_at,
                  MAX(expires_at) AS active_until
           FROM orders WHERE user_id=?""",
        (uid,), one=True,
    )
    orders = await admin.q(
        """SELECT id,plan_id,amount,status,created_at,paid_at,expires_at,
                  remnawave_username,promo_code,promo_percent
           FROM orders WHERE user_id=? ORDER BY created_at DESC LIMIT 50""",
        (uid,),
    )
    tickets = await admin.q(
        """SELECT id,subject,status,created_at FROM support_tickets
           WHERE user_id=? ORDER BY created_at DESC LIMIT 20""",
        (uid,),
    )
    promo = []
    try:
        promo = await admin.q(
            "SELECT code,percent,kind,uses,created_at FROM promo_codes WHERE owner=? LIMIT 20",
            (email,),
        )
    except Exception:
        pass
    referrals = []
    try:
        referrals = await admin.q(
            """SELECT inviter,invitee,created_at FROM quest_referrals
               WHERE inviter=? OR invitee=? LIMIT 20""",
            (email, email),
        )
    except Exception:
        pass
    return {
        "user": {k: user[k] for k in user.keys()},
        "stats": {k: stats[k] for k in stats.keys()} if stats else {},
        "orders": _rows(orders),
        "tickets": _rows(tickets),
        "promo": _rows(promo),
        "referrals": _rows(referrals),
    }
