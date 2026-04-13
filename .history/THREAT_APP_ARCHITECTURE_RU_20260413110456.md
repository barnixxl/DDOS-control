# THREAT APP: Архитектура и полный поток данных

## 1. Общая идея проекта

Проект построен как iOS-клиент на SwiftUI + вычислительное ядро на C#.

- Swift (`ddoccontrol`) отвечает за presentation/UI:
  - экраны;
  - навигацию;
  - отображение метрик;
  - локальные iOS-уведомления.
- C# (`csharp/ThreatAnalysis.*`) отвечает за domain/backend-логику:
  - сетевые запросы к monitored host;
  - агрегацию метрик;
  - оценку порогов;
  - историю метрик;
  - журнал событий;
  - экспорт API в нативную библиотеку для iOS.

Это позволяет держать бизнес-правила в одном месте (C#), а Swift оставить максимально тонким UI-слоем.

---

## 2. Слои и каталоги

## Swift (frontend)

- `ddoccontrol/Views`:
  - `SiteDetailView.swift`: экран мониторинга, отображение вкладок и карточек;
  - `AddSiteView.swift`: форма добавления/редактирования;
  - `EventLogView.swift`: журнал событий и фильтры;
  - остальное — экраны UI/контент.
- `ddoccontrol/Bridge/CBridge.swift`:
  - FFI-обертка над экспортами `ThreatAnalysis.Bridge.dylib`;
  - декодирование/кодирование JSON;
  - единая обработка ошибок bridge.
- `ddoccontrol/Services/NotificationService.swift`:
  - отправка `UNUserNotificationCenter`;
  - проксирование event log и metrics history через C# bridge.
- `ddoccontrol/Models`:
  - `SiteConfiguration`, `MonitoringThresholds`;
  - DTO для bridge-ответов (`SiteMetricsSnapshot`, `AlertEvaluation`, `ValidationResult`);
  - модели для графиков/логов.

## C# (backend/domain)

- `ThreatAnalysis.Contracts`:
  - кросс-слойные DTO (request/response модели).
- `ThreatAnalysis.Core`:
  - бизнес-логика и сервисы:
    - `NetdataMetricsService`;
    - `ThresholdEvaluationService`;
    - `MetricsHistoryStore`;
    - `EventLogStore`;
    - `WebsiteMonitorService`, `ThreatService`, и др.
- `ThreatAnalysis.Bridge`:
  - NativeAOT-export слой (`NativeBridge.cs`);
  - JSON source generation (`SourceGenerationContext.cs`);
  - публичные C ABI entry points, видимые из Swift.

---

## 3. MVVM в текущей реализации

### Site Detail

- **View**: `SiteDetailView`.
- **ViewModel**: `SiteDetailViewModel` (ObservableObject).
- **Model/Domain source**: `CThreatBridge` -> C# bridge -> Core services.

Поток:

1. View инициирует `refreshAsync`.
2. ViewModel вызывает `CThreatBridge.fetchSiteMetricsSnapshot(config:)`.
3. Snapshot применяется к `@Published` полям (`cpuData`, `memoryData`, `networkData` и т.д.).
4. ViewModel вызывает:
   - `appendMetricPoint` для сохранения истории;
   - `evaluateThresholds` для доменной оценки алертов.
5. Swift отправляет локальные уведомления по результату C#-оценки.

### Add Site

- **View**: `AddSiteView`.
- **ViewModel**: `AddSiteViewModel`.
- **Model source**: `CThreatBridge.validateSiteConfig`.

Поток:

1. Пользователь нажимает «Сохранить».
2. View строит `SiteConfiguration`.
3. ViewModel валидирует конфиг через C# (`validate_site_config`).
4. При успехе вызывается сохранение в `SiteConfigStore`.

### Event Log + History

- UI в Swift (`EventLogView`, `MetricsChartView`) получает данные из сервисов.
- Сервисы в Swift (`EventLogService`, `MetricsHistoryService`) обращаются к C# bridge.
- Хранение и фильтрация выполняются в C# (`EventLogStore`, `MetricsHistoryStore`).

---

## 4. FFI: как Swift вызывает C#

Связка построена через NativeAOT `.dylib` + C ABI.

1. В `NativeBridge.cs` методы экспортируются как:
   - `[UnmanagedCallersOnly(EntryPoint = "...")]`.
2. В Swift (`CBridge.swift`) импорт:
   - `@_silgen_name("entry_name")`.
3. Сложные параметры/ответы передаются JSON-строками:
   - Swift кодирует объект в JSON;
   - C# декодирует JSON в DTO;
   - C# возвращает JSON;
   - Swift декодирует в `Decodable`.
4. Память:
   - C# выделяет строку;
   - Swift обязан освободить через `free_native_string`.

---

## 5. Контракты request/response (bridge API)

Ниже текущие ключевые entry points.

### Мониторинг и доменная логика

- `get_site_metrics_snapshot(configJson)` -> `MetricsSnapshotDto`
  - Request: JSON `SiteConfigDto`.
  - Response: JSON snapshot с CPU/Memory/Load/Network/... .

- `evaluate_thresholds(snapshotJson, thresholdsJson, siteName)` -> `AlertEvaluationDto[]`
  - Request:
    - `MetricsSnapshotDto`;
    - `MonitoringThresholdsDto`;
    - имя сайта.
  - Response: список алертов (severity/message/threshold/value).

- `validate_site_config(configJson)` -> `ValidationResultDto`
  - Response:
    - `isValid`;
    - `message`.

### История метрик

- `append_metric_point(siteId, snapshotJson)` -> ack JSON
- `get_metric_history(siteId, range)` -> `MetricDataPointDto[]`
- `get_metric_averages(siteId, range)` -> `MetricAveragesDto`

`range`: `hour | day | week`.

### Event log

- `append_event_log(eventJson)` -> ack JSON
- `get_event_log()` -> `SiteLogEventDto[]`
- `delete_event_log(eventId)` -> ack JSON
- `clear_event_log()` -> ack JSON
- `clear_old_event_log(days)` -> ack JSON

### Legacy / совместимость

- `check_website(url)` -> `WebsiteStatusDto`
- `get_latest_threat_events(count)` -> `ThreatEventDto[]`
- `get_site_dashboard(url)` -> `SiteDashboardDto`

---

## 6. Ошибки и формат ответов

Для новых bridge-методов используется единый error payload:

```json
{"error":"<message>"}
```

Swift-слой (`CBridge.swift`) сначала пробует декодировать `BridgeError`, и только затем основной DTO.

Это предотвращает «тихие» ошибки и позволяет безопасно показывать сообщения в UI.

---

## 7. Сценарий end-to-end (пример)

## Сценарий: обновление метрик на экране сайта

1. `SiteDetailView` появляется на экране.
2. `SiteDetailViewModel.startMonitoring()` запускает таймер.
3. Таймер вызывает `refresh`.
4. `refreshAsync` вызывает bridge:
   - `get_site_metrics_snapshot`.
5. C#:
   - строит endpoint-URL по `SiteConfigDto`;
   - делает HTTP-запросы к Netdata;
   - агрегирует значения в `MetricsSnapshotDto`;
   - сериализует JSON и возвращает в Swift.
6. Swift:
   - обновляет `@Published` поля;
   - отправляет snapshot в `append_metric_point`;
   - запрашивает `evaluate_thresholds`.
7. C# возвращает список алертов.
8. Swift отправляет локальные нотификации для warning/critical.
9. UI автоматически перерисовывается из `@Published`.

---

## 8. Сборка библиотеки

Команда пересборки bridge:

```bash
dotnet publish csharp/ThreatAnalysis.Bridge/ThreatAnalysis.Bridge.csproj -c Release -r ios-arm64
```

Публикуемый артефакт:

- `csharp/ThreatAnalysis.Bridge/bin/Release/net9.0/ios-arm64/publish/ThreatAnalysis.Bridge.dylib`

Для iOS target библиотека копируется в:

- `ddoccontrol/ThreatAnalysis.Bridge.dylib`

`xcodeproj` уже содержит embed-настройки для этой библиотеки.

---

## 9. Что считается frontend/backend в этом проекте

- Frontend (Swift):
  - компоненты UI;
  - local user interactions;
  - отображение данных;
  - iOS notifications delivery.

- Backend/Domain (C#):
  - внешние HTTP calls к целевому серверу;
  - парсинг/агрегация/бизнес-вычисления;
  - оценка порогов;
  - хранение истории и event log;
  - контрактный слой ответа для фронта.

---

## 10. Рекомендации на следующий шаг

1. Вынести `SiteDetailViewModel` в отдельный файл `ViewModels/` (чистый MVVM по структуре проекта).
2. Добавить bridge endpoint для `serverInfo` (чтобы карточка overview заполнялась не `nil`).
3. При необходимости вынести `NotificationSeverity` UI-атрибуты (`Color`, `icon`) из доменного enum в presentation mapper.
4. Добавить smoke UI тесты:
   - add site;
   - refresh snapshot;
   - threshold notification;
   - history/chart rendering.
