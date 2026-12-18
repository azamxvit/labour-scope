# SkillScope Mobile (Flutter)

Мобильный клиент SkillScope: те же токены дизайна, что и в вебе (`frontend/src/index.css`): акцент `#4F5AE8`, шрифт Inter, радиусы и тени.

| Таск | Экран | Бэкенд |
| --- | --- | --- |
| 1 | Вход / регистрация, профиль, смена пароля, выход | реальный `/api/auth/*` |
| 2 | Форма отзыва наставника (фото опционально) | мок, контракт ниже |
| 3 | Карточка приоритетного навыка (read-only) | мок, контракт ниже |

## Запуск

```bash
docker-compose up --build          # бэкенд на :8000 (admin / admin123)
cd mobile && flutter pub get
flutter run                         # iOS-симулятор → localhost, Android-эмулятор → 10.0.2.2

# реальное устройство в той же сети
flutter run --dart-define=API_BASE=http://192.168.1.10:8000
# когда появятся эндпоинты таска 2 и 3
flutter run --dart-define=USE_MOCKS=false
```

Тесты:

```bash
flutter test                                    # модели + экран авторизации
flutter drive --driver=test_driver/integration_test.dart \
  --target=integration_test/app_flow_test.dart  # e2e против живого бэкенда, скриншоты в build/screenshots
```

## Как устроено

- `lib/core/token_storage.dart`: JWT хранится в `flutter_secure_storage` (Keychain / EncryptedSharedPreferences).
- `lib/core/api_client.dart`: Dio, `Bearer` на каждый запрос. Ответ 401 на защищённом запросе вызывает `AuthController.handleUnauthorized()`, после чего `AuthGate` возвращает на экран входа с сообщением «Сессия истекла». Ошибки бэкенда переведены на русский.
- `lib/data/*_repository.dart`: у отзывов и навыков есть интерфейс и две реализации, `Api…` и `Mock…`. Переключаются флагом `USE_MOCKS`, экраны менять не нужно.
- `lib/ui/widgets/motion.dart`: общая анимация: одна кривая `cubic-bezier(0.22, 1, 0.36, 1)`, появление с подъёмом и задержкой между элементами, сжатие при нажатии, счётчик чисел. При системной настройке «уменьшить движение» появление отключается.

## Черновик контракта для бэкенда (согласовать)

### POST /api/mentor-reviews: `multipart/form-data`, Bearer

| Поле | Тип | Обяз. |
| --- | --- | --- |
| `specialty_code` | string, например `07140100` | да |
| `organization` | string, 2–120 символов | да |
| `skill_text` | string, 3–200 символов | да |
| `comment` | string, 10–1000 символов | да |
| `photo` | file (jpeg/png) | нет |

Ответ `201`:

```json
{ "id": 1, "specialty_code": "07140100", "organization": "ТЭЦ-3", "skill_text": "…",
  "comment": "…", "photo_url": "/media/reviews/1.jpg", "created_at": "2026-12-17T10:00:00" }
```

`organization` — место работы наставника. Обязательное: карточка навыка считает **разных
работодателей**, и отзыв без него не может попасть в `employer_count`, а бэкенду нечего
положить в `sources[].employer` для строки типа `mentor_review`.

`region` в отзыве не передаётся — пилот идёт по одной области (Павлодарская), бэкенд
проставляет её сам. Если областей станет несколько, поле придётся добавить.

Справочники для формы: `GET /api/specialties` → `[{ "code", "title" }]`, `GET /api/skills?specialty_code=…` → `[{ "id", "name" }]` (подсказки формулировок).

### GET /api/skills/priority и GET /api/skills/{id}: Bearer

```json
{
  "id": 1,
  "name": "Диагностика промышленных контроллеров",
  "aliases": ["поиск неисправностей ПЛК"],
  "specialty": { "code": "07140100", "title": "Автоматизация и управление технологическими процессами" },
  "region": "Павлодарская область",
  "employer_count": 6,
  "vacancy_count": 9,
  "total_vacancies": 26,
  "sources": [
    { "employer": "…", "type": "vacancy | mentor_review", "quote": "…", "date": "2026-11-12" }
  ],
  "module_change": {
    "module_code": "ПМ 04", "module_title": "…",
    "current_outcome": "…", "proposed_outcome": "…", "hours": 12
  },
  "check_task": { "title": "…", "description": "…", "criteria": ["…"] }
}
```

`employer_count` — число разных работодателей после дедупликации вакансий. `total_vacancies` — сколько всего вакансий по специальности, из этого поля считается доля.

Пример набора лежит в `lib/data/demo_data.dart`. Тест `test/widget_test.dart` проверяет, что он разбирается моделью.
