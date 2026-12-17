# AlphaVPN Admin App

Flutter-приложение для администрирования сервиса AlphaVPN. Ходит в мобильное API
`/api/admin/mobile/*` на `alphavpnshop.ru` (backend FastAPI в `/opt/alphavpn/backend`).

## Сборка

- `admin_app/` — приложение, точка входа `lib/main.dart` (все экраны подключены через `part`).
- Android-проект генерируется в CI (`flutter create --platforms=android`), в репозитории его нет.
- CI собирает **release** и подписывает тем же ключом `ci/debug.keystore`, что и раньше: подпись
  стабильна, обновления встают поверх без переустановки.

### Обязательно для release-сборки

Шаблон Flutter объявляет `android.permission.INTERNET` только в debug/profile-манифестах.
В release-сборке разрешения нет, и приложение не может выйти в сеть: ошибка выглядит как
`Failed host lookup ... No address associated with hostname`, хотя сеть и DNS исправны.
CI добавляет `INTERNET`, `ACCESS_NETWORK_STATE` и `REQUEST_INSTALL_PACKAGES` в манифест и
проверяет их наличие через `aapt` — не удалять эти шаги.

## Обновления из приложения

`lib/update.dart` читает `https://alphavpnshop.ru/download/admin-version.json`, сравнивает
`versionCode`, качает APK, сверяет `sha256` и открывает установщик. Фид публикуется вручную:
APK кладётся в `/opt/alphavpn/frontend/download/`, рядом пишется JSON с версией, размером и хешем.

## Сеть

`lib/api.dart` при отказе системного DNS определяет адрес через DoH по IP (`1.1.1.1`, `8.8.8.8`)
и подключается к полученному адресу, сохраняя проверку сертификата по имени хоста.

## Тесты

`flutter analyze` должен быть без замечаний (CI падает на любом info), `flutter test` — зелёный.
