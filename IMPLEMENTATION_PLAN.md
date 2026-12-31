# План работ — админка AlphaVPN (alphavpn-admin-app)

Отметка `[x]` — после зелёного `scripts/check.sh` и коммита.

## Фаза 0 — гигиена и обвязка

- [ ] 0.1 Гигиена: apk-check.zip и apk-extracted/ сняты с индекса, .gitignore дополнен
- [ ] 0.2 Файлы состояния
- [ ] 0.3 Хуки OpenHands
- [ ] 0.4 check.sh и verify.sh
- [ ] 0.5 setup.sh
- [ ] 0.6 CI: check / release / e2e
- [ ] 0.7 Самопроверка, harness.sha256, пуш

## Шаг 1 — MVP-срез (связка с клиентом)

- [ ] 1.1 Показ юзера по подписке (список и карточка)
- [ ] 1.2 Изменение лимита юзера через FastAPI
- [ ] 1.3 Клиент видит изменение лимита

## Шаг 2 — dashboard

- [ ] 2.1 live-метрики: ноды онлайн, CPU/RAM/uptime, трафик
- [ ] 2.2 графики, pull-to-refresh, skeleton

## Шаг 3 — пользователи

- [ ] 3.1 список: поиск, фильтры, сортировка, пагинация
- [ ] 3.2 карточка: трафик, лимит, срок, статус, squads, HWID
- [ ] 3.3 CRUD, продление, сброс, вкл/выкл, удаление
- [ ] 3.4 bulk-операции
- [ ] 3.5 подписка: ссылка, QR, share
- [ ] 3.6 заметки и теги

## Шаг 4 — инфраструктура

- [ ] 4.1 ноды: метрики, вкл/выкл, рестарт, конфиг
- [ ] 4.2 hosts, squads, config profiles
- [ ] 4.3 редактор Xray-JSON с валидацией и diff
- [ ] 4.4 API-токены, infra-billing, health

## Шаг 5 — remote control

- [ ] 5.1 remote config, feature flags
- [ ] 5.2 forced и soft update, kill switch, maintenance mode
- [ ] 5.3 push и broadcast с сегментацией, announce

## Шаг 6 — добор

- [ ] 6.1 маршруты до 15+ с тестами и состояниями
- [ ] 6.2 Material 3, палитра и типографика как у клиента
- [ ] 6.3 доступность: TalkBack, контраст AA, таргеты >=48dp
- [ ] 6.4 экспорт CSV/JSON, offline-кэш с очередью мутаций
- [ ] 6.5 релиз: APK и AAB, подпись, Tier B
