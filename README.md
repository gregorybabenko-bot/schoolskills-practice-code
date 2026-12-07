# Кейс-задача № 4. Веб-приложение SchoolSkills.pro (Delphi WebBroker ISAPI + IIS + MS SQL Server)

## 1. Анализ существующих информационных систем с веб-архитектурой
| Система | Архитектура | Возможности | Применение в компании (ИП, проект SchoolSkills.pro) |
|---|---|---|---|
| Moodle | веб-сервер + PHP + СУБД (MySQL/PostgreSQL/MS SQL), доступ через браузер | курсы, тесты, журнал оценок, форумы | образец организации каталога курсов и учёта прохождения |
| Битрикс24 | облачная/коробочная веб-система (PHP + MySQL) | CRM, задачи, документы, корпоративный портал | учёт заявок на обучение и задач небольшой команды |
| 1С:Предприятие (веб-клиент) | сервер 1С + веб-сервер (IIS/Apache) + СУБД (MS SQL/PostgreSQL) | бухгалтерия, учёт, отчётность через браузер | бухгалтерский и налоговый учёт ИП |

Общее для всех систем: трёхзвенная архитектура «браузер — веб-сервер с логикой приложения — СУБД»,
централизованное хранение данных, доступ с любого устройства без установки клиента.
Именно эта архитектура реализована в учебном приложении ниже (браузер → IIS + ISAPI DLL на Delphi → MS SQL Server).

## 2. Приложение
Функция: одна страница со списком образовательных курсов из таблицы `dbo.Courses`.
Архитектура: браузер → IIS → ISAPI-библиотека `SchoolSkillsWeb.dll` (Delphi, WebBroker; собрана в Delphi 13 Community Edition, в задании — Delphi 10.2) → ADO (dbGo) → MS SQL Server.

| Файл | Назначение |
|---|---|
| `delphi/SchoolSkillsWeb.dpr` | проект ISAPI-библиотеки (WebBroker) — для сверки с проектом, созданным мастером |
| `delphi/WebModuleUnit.pas/.dfm` | обработчик запроса `/`: подключение к MS SQL Server через ADO, запрос, ответ в UTF-8 |
| `delphi/CourseView.pas` | формирование HTML с экранированием данных |
| `delphi/SchoolSkillsWeb.ini.example` | строка подключения (вне исходного кода) |
| `delphi/SchoolSkillsWeb.res` | пустой ресурсный файл для `{$R *.res}` (нужен при сборке из командной строки) |
| `sql/schoolskills_create.sql` | создание БД `SchoolSkills`, таблицы `Courses`, тестовые данные |
| `sql/grant_iis_apppool.sql` | право `SELECT` для учётной записи пула приложений IIS |
| `WINDOWS_STEPS.md` | фактическая конфигурация, пошаговая инструкция: SQL Server, TCP/IP, IIS, сборка, проверочные команды, скриншоты |
| `windows/case4_windows.ps1` | скрипт для Windows: поиск Delphi и dcc32, сборка, БД, настройка IIS, функциональные тесты FT-1…FT-9, журнал |

Почему ADO, а не FireDAC: в Delphi 10.2 Professional и Community FireDAC не подключается к MS SQL Server
(клиент-серверные драйверы FireDAC — только в Enterprise/Architect). ADO (dbGo) есть во всех редакциях,
а OLE DB-провайдер `SQLOLEDB` входит в состав Windows.

Безопасность: запрос статический (нет пользовательского ввода → нет SQL-инъекции); вывод экранируется
(`HtmlEscape`) от XSS; строка подключения хранится в ini рядом с DLL, а не в коде; пулу приложений IIS
выдаётся только `SELECT` на `dbo.Courses`; при ошибке БД пользователь получает HTTP 500 и нейтральное сообщение.
Потоки IIS не инициализируют COM, поэтому обработчик вызывает `CoInitializeEx`/`CoUninitialize`.

Исходники .pas/.dpr сохранены в UTF-8 **с BOM**: без BOM Delphi 10.2 читает файл как ANSI (cp1251),
и кириллица на странице искажается.

## 3. Сборка и развёртывание
Фактическая конфигурация (07.12.2026) и порядок развёртывания — [`WINDOWS_STEPS.md`](WINDOWS_STEPS.md).

## 4. Что проверено фактически
| Проверка | Как | Статус |
|---|---|---|
| `sql/schoolskills_create.sql` | выполнен на MS SQL Server 2022 | PASS |
| Запрос из `WebModuleUnit.pas` | выполнен на MS SQL Server 2022: 3 строки, сортировка | PASS |
| Учётная запись только для чтения | SELECT разрешён, DELETE запрещён (SQL Server 2022) | PASS |
| `sql/grant_iis_apppool.sql` | синтаксис (SET PARSEONLY) на SQL Server 2022 | PASS; выполнение — только в Windows |
| `CourseView.pas` | скомпилирован и выполнен (Free Pascal 3.2.2, режим delphiunicode): 7 проверок | PASS |
| `WebModuleUnit.pas` | синтаксис и типы — Free Pascal со стабами WebBroker/ADO | PASS (не заменяет компиляцию в Delphi) |
| Компиляция в Delphi 13 Community Edition (Debug, Win32) | Windows, 07.12.2026: Success, 0 ошибок / 0 предупреждений / 0 подсказок, 185 строк; скриншот | PASS |
| Развёртывание на IIS, подключение ADO (SQLOLEDB) по TCP/IP 127.0.0.1:1433, вывод 3 курсов в браузере, кириллица | Windows, 07.12.2026 (данные обучающегося) | PASS |
| Страница ошибки и журнал ошибок при недоступной БД | Windows, 07.12.2026: получено `[DBNETLIB][ConnectionOpen (Connect()).]`, причина устранена | PASS |
| Компиляция в Delphi 10.2 | Delphi 10.2 не использовалась | NOT RUN |
| Окончательная редакция `WebModuleUnit.pas` (журнал через `[Log] ErrorFile`) | Windows, 07.12.2026: Delphi 13 — 0 ошибок / 0 предупреждений / 0 подсказок; DLL в IIS; HTTP 200; 3 курса; TCP/IP | PASS |
| Скрипт `windows/case4_windows.ps1` (ENV-1…ENV-5, FT-1…FT-9) | Windows 11 Pro, 07.12.2026 21:18:26, запуск через `-Command` | 14/14 PASS |
