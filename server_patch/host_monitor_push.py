#!/usr/bin/env python3
"""Push Alpha Agent host metrics to the authenticated AlphaVPN mobile-admin API."""
from __future__ import annotations

import hashlib
import hmac
import json
import os
import sys
import time
from datetime import datetime, timezone
from pathlib import Path
from urllib.request import Request, urlopen
from urllib.error import URLError, HTTPError

BASE = Path("/opt/alpha-agent/monitoring")
SNAPSHOT_CANDIDATES = (
    BASE / "data" / "snapshot.json",
    BASE / "snapshot.json",
)
BACKUP_CANDIDATES = (
    BASE / "data" / "backup-status.json",
    BASE / "backup-status.json",
)
MAX_SNAPSHOT_BYTES = 192 * 1024
MAX_BACKUP_BYTES = 48 * 1024


def read_json(path: Path, limit: int):
    raw = path.read_bytes()
    if len(raw) > limit:
        raise ValueError(f"{path} exceeds size limit")
    value = json.loads(raw.decode("utf-8"))
    if not isinstance(value, dict):
        raise ValueError(f"{path} must contain a JSON object")
    return value


def first_existing(env_name: str, candidates: tuple[Path, ...]):
    configured = os.getenv(env_name, "").strip()
    if configured:
        path = Path(configured)
        if not path.is_file():
            raise FileNotFoundError(f"{env_name} does not exist: {path}")
        return path
    for path in candidates:
        if path.is_file():
            return path
    raise FileNotFoundError(f"No monitoring snapshot found: {', '.join(map(str, candidates))}")


def main() -> int:
    secret = os.getenv("ALPHA_MONITORING_HMAC_SECRET", "")
    if len(secret) < 32:
        raise RuntimeError("ALPHA_MONITORING_HMAC_SECRET must contain at least 32 characters")
    url = os.getenv("ALPHA_MONITORING_URL", "").strip()
    if not url.startswith("https://"):
        raise RuntimeError("Set ALPHA_MONITORING_URL to an explicit HTTPS test endpoint")
    snapshot_path = first_existing("ALPHA_MONITORING_SNAPSHOT", SNAPSHOT_CANDIDATES)
    snapshot = read_json(snapshot_path, MAX_SNAPSHOT_BYTES)
    if not isinstance(snapshot.get("host"), dict) or not isinstance(snapshot.get("docker"), dict):
        raise ValueError("snapshot.json has an unexpected schema")

    backup = None
    backup_configured = os.getenv("ALPHA_BACKUP_STATUS_PATH", "").strip()
    backup_path = Path(backup_configured) if backup_configured else next(
        (p for p in BACKUP_CANDIDATES if p.is_file()), None
    )
    if backup_configured and (backup_path is None or not backup_path.is_file()):
        raise FileNotFoundError(f"ALPHA_BACKUP_STATUS_PATH does not exist: {backup_path}")
    if backup_path is not None and backup_path.is_file():
        backup = read_json(backup_path, MAX_BACKUP_BYTES)

    payload = {
        "sent_at": datetime.now(timezone.utc).isoformat(),
        "snapshot": snapshot,
        "backup": backup,
    }
    body = json.dumps(payload, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    timestamp = str(int(time.time()))
    signature = hmac.new(
        secret.encode("utf-8"),
        timestamp.encode("ascii") + b"." + body,
        hashlib.sha256,
    ).hexdigest()
    request = Request(
        url,
        data=body,
        headers={
            "Content-Type": "application/json",
            "X-Alpha-Monitoring-Timestamp": timestamp,
            "X-Alpha-Monitoring-Signature": signature,
            "User-Agent": "AlphaVPN-Host-Monitor/1.0",
        },
        method="POST",
    )
    try:
        with urlopen(request, timeout=8) as response:
            result = json.loads(response.read(4096).decode("utf-8"))
            if response.status != 200 or not result.get("ok"):
                raise RuntimeError(f"monitoring API rejected payload: HTTP {response.status}")
            print("OK: host monitoring snapshot delivered")
            return 0
    except HTTPError as exc:
        detail = exc.read(1024).decode("utf-8", "replace")
        raise RuntimeError(f"monitoring API HTTP {exc.code}: {detail}") from exc
    except URLError as exc:
        raise RuntimeError(f"monitoring API connection failed: {exc.reason}") from exc


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except Exception as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        raise SystemExit(1)
