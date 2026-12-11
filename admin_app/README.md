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

- Адаптивная тёмная панель: боковая навигация на широких экранах, нижняя навигация + центр разделов на телефонах.
- Карточки метрик и состояния строятся только на фактических ответах API; тестовые значения не подставляются.
- Действия клиентов и подписок — в диалогах с подтверждением опасных операций. Успех/ошибка каждой операции отображается пользователю.
- Платежи, VPN-серверы и каналы уведомлений — только чтение до появления соответствующих write-endpoints на backend.
- Общие UI-компоненты: `GlassCard`, `EmptyStateView`, `ErrorBanner`, `SectionHeader` — единые empty/error состояния по модулям.

## Сборка и проверки

Из каталога `admin_app`:

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --debug --dart-define=ALPHA_ADMIN_API_BASE_URL=https://alphavpnshop.ru
```

GitHub Actions (`alpha-admin-ultra-v4.yml`) выполняет analyze, widget tests, debug APK build и проверку подписи при изменениях в этой папке на ветке `admin/ultra-v5-command-center-20261212`.

## Ultra v5 — Command Center

- Mobile command center с launcher всех разделов вместо перегруженного bottom bar.
- Dashboard shortcuts ко всем существующим модулям.
- Глобальный поиск по существующим list API (users / subscriptions / orders).
- Payments remain read-only; server and notification controls remain limited to capabilities exposed by the current API.

## Ultra v5 reliability + shared UI pass

- Global search dialog не закрывается, пока идут последовательные API-запросы.
- Индикатор соединения на dashboard различает: попытку, успешный ответ и ошибку API.
- Закрытие тикета поддержки требует явного подтверждения.
- Единые empty/error баннеры и glass-карточки для списков и поддержки.
- Расширенные widget-тесты: login, empty/error UI, theme widgets, exception model.

## Backend gaps (не реализовано в приложении намеренно)

Требуют серверной поддержки до появления в UI:

| Функция | Причина |
|---------|---------|
| Изменение статуса/суммы платежа | Нет безопасного mobile write API; платежи read-only |
| Перезапуск VPN-узлов / restore | Опасные production-операции; endpoints не предоставляются mobile admin |
| Push / массовая рассылка уведомлений | Backend возвращает только статусы каналов; `push: false` |
| Управление секретами (SMTP, tokens) | Secrets не отдаются клиенту; `secrets_exposed: false` |
| Пагинация support tickets offset | Список использует limit; offset есть в extension-скрипте, клиент может расширить при необходимости |
| Live WebSocket метрики | Нет mobile realtime API |

Для тестового окружения расширения endpoints описаны в `tools/apply_backend_mobile_extensions.py` (только тестовая копия backend, не production).

## Verification boundary

GitHub Actions проверяет static analysis, widget tests, упаковку APK и подпись. Это **не** доказывает, что live production backend принимает каждый mobile admin route. Совместимость с production API нужно подтверждать отдельно с валидными admin-credentials. Эта ветка не меняет production backend, платежи Platega, webhook или механизмы restore.
