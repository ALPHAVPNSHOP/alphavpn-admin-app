# Передача смены — админка

## Состояние

Ветка `phase-0-harness`. Обвязка готова, `verify.sh` падает с перечнем из 8 пунктов.

## Следующий шаг

1. `.openhands/setup.sh` — Flutter и JDK.
2. `cd admin_app && flutter pub get && flutter test` — получить первый отчёт тестов.
3. Задача 1.1 из `IMPLEMENTATION_PLAN.md`.
4. `scripts/check.sh`, затем коммит и пуш.

## Команды

```bash
.openhands/setup.sh
scripts/check.sh
scripts/verify.sh
git push -u origin phase-0-harness
```
