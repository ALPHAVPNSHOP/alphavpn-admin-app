# Принятые решения — админка

## D1. Стек не меняется

Админка остаётся на Flutter (`admin_app/`), как и было. Никакого переписывания.
Бэкенд — существующий FastAPI в `/opt/alphavpn/backend`, мобильное API `/api/admin/mobile/*`.
Node/Fastify не создаётся.

## D2. Обвязка перенесена из клиентского репозитория

Хуки, `check.sh`, `verify.sh` и `gate.py` общие по смыслу, но пороги разные:

- `scripts/gate.config.json`: `screen_min = 15`, `coverage_min = 60`,
  `require_vpn_artifacts = false`, `require_vpn_manifest = false`.
- Проверки нативных библиотек Xray и класса VpnService к админке неприменимы —
  она не содержит VPN-кода.

## D3. Замеры окружения

Песочница: 4 vCPU, 15 ГиБ RAM, 25 ГБ диска, docker есть, KVM нет.
Сервер 179.253.146.15: 961 МиБ RAM, сборщиком не используется.
Flutter ставится `.openhands/setup.sh`, CI — GitHub Actions.

## D4. Боевая панель — только чтение

`guard.py` блокирует мутирующие запросы к 179.253.146.15. Для записи поднимается
тестовый инстанс Remnawave в docker.
