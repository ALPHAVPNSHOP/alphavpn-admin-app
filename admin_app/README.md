# AlphaVPN Admin (Android)

A standalone Flutter Android application for AlphaVPN administrators.

## Isolation and safety

- Separate application ID: `ru.alphavpn.admin`.
- Separate Flutter project in `admin_app/`.
- Does not replace, modify, or share the VPN client's application ID or VPN runtime.
- CI builds only this directory and uploads a debug APK artifact.
- No production API credentials or administrator passwords are stored in the repository.

## Current implementation stage

This first stage establishes the independent Android app, dark admin UI, login flow, secure token storage, navigation and typed API boundary. The production admin API must be implemented and verified before live management actions are enabled. Until then, the app must not display fabricated production metrics or pretend that management actions succeeded.

## Planned modules

1. Overview and service health
2. User accounts and devices
3. Subscriptions and orders
4. Payments
5. VPN nodes / Remnawave
6. Support tickets and conversations
7. Push/in-app notifications
8. App versions and announcements
9. Audit log and protected operations

## API contract (to be implemented and security-reviewed)

Base URL defaults to `https://alphavpnshop.ru` and can be overridden at build time with `--dart-define=ALPHA_ADMIN_API_BASE_URL=...`.

The mobile admin API is intentionally namespaced separately from customer endpoints. Proposed routes:
- `POST /api/admin/mobile/auth/login`
- `GET /api/admin/mobile/overview`
- `GET /api/admin/mobile/users`
- `GET /api/admin/mobile/subscriptions`
- `GET /api/admin/mobile/payments`
- `GET /api/admin/mobile/servers`
- `GET /api/admin/mobile/support/tickets`
- `GET /api/admin/mobile/notifications`
- `GET /api/admin/mobile/audit`

These routes are a contract proposal, not a claim that they already exist. Server-side role checks, short-lived access tokens, refresh/revocation, rate limits, audit records, and explicit confirmation for destructive actions are required before production use.

## Build

From this directory:
```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```
