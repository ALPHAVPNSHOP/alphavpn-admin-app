# AlphaVPN Admin (Android)

Отдельное Flutter-приложение администратора AlphaVPN.

## Изоляция

- Отдельный Android application ID: `ru.alphavpn.alphavpn_admin`.
- Проект находится в `admin_app/` и не заменяет клиент AlphaVPN.
- Стабильное VPN-приложение, его package ID, VPN-ядро и авторизация не затрагиваются.
- APK собирается отдельным GitHub Actions workflow.
- Пароли, API-токены и production-секреты не хранятся в репозитории.

## Подключённые разделы

1. **Обзор:** реальные счётчики клиентов, заказов, оплаты и последние заказы.
2. **Клиенты:** поиск, карточка клиента, подтверждение email, смена пароля, блокировка и разблокировка. Блокировка завершает активные сессии; действие подтверждается в интерфейсе.
3. **Подписки:** список, продление, лимиты устройств и трафика, статус, сброс трафика и отзыв через Remnawave с подтверждением опасных действий.
4. **Платежи:** поиск, история и детали; изменение статуса или суммы из приложения не предусмотрено.
5. **VPN-серверы:** фактические показатели backend, БД и локальных ресурсов. Перезапуск и опасные серверные операции не предоставляются.
6. **Поддержка:** фильтры, просмотр переписки, ответы и закрытие обращений.
7. **Уведомления:** отображение статуса настроенных каналов. Внешняя отправка и push не заявляются и не выполняются.
8. **Журнал действий:** просмотр аудита административных действий.
9. **Настройки:** статусы интеграций без раскрытия секретов и редактирование только числовых параметров, которые сервер возвращает в белом списке `editable` с диапазонами min/max.

## API

Production base URL по умолчанию: `https://alphavpnshop.ru`. Для тестовой сборки можно задать `--dart-define=ALPHA_ADMIN_API_BASE_URL=...`.

Используются маршруты `/api/admin/mobile/*`. Авторизация — Bearer token в защищённом хранилище Android. Все административные операции проверяются сервером и журналируются согласно backend API. Платёжные данные доступны только для чтения.

## Интерфейс и операции

- Обновлённая адаптивная тёмная панель с отдельной боковой навигацией на широких экранах и нижней навигацией на телефонах.
- Карточки метрик и состояния построены на фактических ответах API; тестовые значения не подставляются.
- Действия клиентов и подписок доступны в прокручиваемых диалогах с переносом кнопок на узких экранах. Успех/ошибка каждой операции отображается пользователю.
- Платежи остаются только для чтения. VPN-серверы и каналы уведомлений остаются только для чтения до появления соответствующих серверных write-endpoints.

## Сборка и проверки

Из каталога `admin_app`:

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --debug --dart-define=ALPHA_ADMIN_API_BASE_URL=https://alphavpnshop.ru
```

GitHub Actions автоматически выполняет analyze, widget tests и debug APK build при изменениях в этой папке.

## Ultra v4 visual refresh

- Deep graphite background with mint, electric-blue and violet ambient lighting.
- Refined glass-style surfaces, stronger hierarchy, adaptive spacing and high-contrast controls.
- Existing server-backed admin features and API contracts are preserved; payment operations remain read-only and destructive actions retain confirmation flows.


## Ultra v5 — Command Center

- Mobile command center with a dedicated all-sections launcher instead of hiding important tools in a cramped bottom bar.
- Dashboard shortcuts to every existing admin module: users, subscriptions, payments, VPN nodes, support, notifications, audit and settings.
- Global search across existing customer, subscription and order list APIs; selecting a result opens its module with the query prefilled.
- Unified visual hierarchy for module headers, descriptions and refresh controls.
- Search uses existing read-only list endpoints and does not introduce new server routes or mutate records.
- Existing API contracts, authentication and server-side authorization remain unchanged. No mock data or new backend endpoints were introduced.
- Payments remain read-only; server and notification controls remain limited to capabilities exposed by the current API.


## Ultra v5 reliability pass

- Global search dialog cannot be dismissed while its sequential API requests are still running, preventing late UI updates after disposal.
- Dashboard connection indicator distinguishes an initial connection attempt, a confirmed API response, and an API error; it no longer displays a green/connected state before the first successful response.
- Closing a support ticket now requires an explicit confirmation.
- The global search and all module lists continue to use existing read endpoints. No payment mutation, production server restart, restore, or secret-management operation is exposed by this app.

## Verification boundary

GitHub Actions verifies Dart static analysis, widget tests, APK packaging, and APK signature. These checks do not prove that the live production backend accepts every mobile admin route. Live API compatibility must be verified against the deployed backend separately; this branch does not change the production backend or payment/restore flows.
