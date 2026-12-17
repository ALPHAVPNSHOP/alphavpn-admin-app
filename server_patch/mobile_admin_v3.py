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
