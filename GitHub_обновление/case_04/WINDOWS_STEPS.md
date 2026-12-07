# Кейс-задача № 4. Пошаговая инструкция для Windows

Приложение собрано и запущено на Windows 07.12.2026 (Delphi 13 Community Edition, IIS, MS SQL Server) —
фактическая конфигурация приведена в первом разделе. Остальные разделы — порядок развёртывания
с нуля на другом компьютере.

Время: около 1–1,5 часа (из них ~30 минут — установка SQL Server и SSMS).

## Фактическая конфигурация, на которой приложение запущено 07.12.2026

| Параметр | Значение |
|---|---|
| Среда разработки | Delphi 13 Community Edition (в задании указана Delphi 10.2; сборка в 10.2 не проверялась) |
| Проект | `case_04\delphi\SchoolSkillsWeb.dproj`, конфигурация Debug, платформа Windows 32-bit |
| Результат сборки | Success; ошибок 0, предупреждений 0, подсказок 0; 185 строк. Окончательная редакция (журнал ошибок через ini) — также 0 / 0 / 0, установлена в IIS |
| DLL | `case_04\delphi\SchoolSkillsWeb.dll` (выходная папка проекта — сама папка `delphi`) |
| IIS | сайт `Default Web Site`, приложение `/SchoolSkills`, пул `SchoolSkillsPool` (без CLR, 32-bit, ApplicationPoolIdentity), папка `C:\inetpub\SchoolSkills` |
| Адрес | `http://localhost/SchoolSkills/SchoolSkillsWeb.dll` |
| SQL Server | экземпляр по умолчанию `MSSQLSERVER`, TCP/IP включён, `127.0.0.1:1433`, Windows-аутентификация |
| Права в БД | `IIS APPPOOL\SchoolSkillsPool` — только `SELECT` на `dbo.Courses` |
| ОС | Windows 11 Pro |
| Итоговая проверка | 07.12.2026 21:18:26, `case4_windows.ps1 -Steps Check,Test`: ENV-1…ENV-5 и FT-1…FT-9 — 14/14 PASS |
| ini | `C:\inetpub\SchoolSkills\SchoolSkillsWeb.ini` — как в `delphi\SchoolSkillsWeb.ini.example` |

### Включение TCP/IP для экземпляра MSSQLSERVER

Без этого ADO (SQLOLEDB) выдаёт `[DBNETLIB][ConnectionOpen (Connect()).] SQL Server не существует, или доступ запрещён`.

1. `SQL Server Configuration Manager` → `Сетевая конфигурация SQL Server` → `Протоколы для MSSQLSERVER` → `TCP/IP` → `Включить`.
2. `TCP/IP` → `Свойства` → вкладка `IP-адреса`: в блоке с адресом `127.0.0.1` — `Включено = Да`,
   `Динамические TCP-порты` — пусто, `TCP-порт` = `1433`.
3. Перезапустите службу `SQL Server (MSSQLSERVER)`.
4. В ini: `Data Source=127.0.0.1,1433;Network Library=DBMSSOCN;` (принудительно TCP/IP).

### Журнал технических ошибок

Обработчик в `WebModuleUnit.pas` записывает класс и текст исключения в файл из параметра
`[Log] ErrorFile` ini-файла (по умолчанию `C:\SchoolSkills\logs\error.txt`); посетитель видит только
нейтральную страницу с кодом 500. Право записи для пула (PowerShell от администратора, одна строка):
```powershell
New-Item -ItemType Directory -Force C:\SchoolSkills\logs | Out-Null; icacls C:\SchoolSkills\logs /grant "IIS APPPOOL\SchoolSkillsPool:(OI)(CI)M"
```
Журнал содержит технические сведения о сервере — в GitHub и в отчёт его не выкладывать.

### Проверочные команды (каждая — одна строка, PowerShell от администратора, из папки проекта)

| Что проверяется | Команда | Ожидается |
|---|---|---|
| HTTP-статус | `(Invoke-WebRequest -UseBasicParsing http://localhost/SchoolSkills/SchoolSkillsWeb.dll).StatusCode` | `200` |
| Количество курсов | `sqlcmd -S tcp:127.0.0.1,1433 -E -C -h -1 -W -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM SchoolSkills.dbo.Courses"` | `3` |
| Работа TCP/IP | `sqlcmd -S tcp:127.0.0.1,1433 -E -C -h -1 -W -Q "SET NOCOUNT ON; SELECT net_transport, local_tcp_port FROM sys.dm_exec_connections WHERE session_id = @@SPID"` | `TCP 1433` |
| Журнал case4_windows_log.txt (реальные тесты FT-1…FT-9) | `powershell -ExecutionPolicy Bypass -Command "& '.\case_04\windows\case4_windows.ps1' -Steps Check,Test"` | итог «Все выполненные проверки: PASS» |
| Файлы, которые нельзя публиковать | `Get-ChildItem -Recurse -File \| Where-Object { $_.Extension -in '.ini','.dll','.exe','.dcu','.log','.identcache' -or $_.Name -in 'error.txt','case4_windows_log.txt' } \| Select-Object -ExpandProperty FullName` | пусто (`.ini.example` допускается) |
| Персональные данные и пароли в тексте | `Get-ChildItem -Recurse -File -Exclude *.res,*.png \| Select-String -Pattern '(?<!\d)\d{12}(?!\d)','(?<!\d)\d{15}(?!\d)','Password=[^<;\s]+;',"PASSWORD\s*=\s*N'[^<{]" \| Select-Object Path,LineNumber,Line` | пусто (ищет 12- и 15-значные номера — ИНН, ОГРНИП — и пароли) |

Последние две команды выполняются в папке, которая публикуется на GitHub (`submission\github_upload`).
Тест FT-7/FT-8 на время подменяет имя базы в ini и затем возвращает исходную строку подключения.

## Быстрый путь: скрипт `windows\case4_windows.ps1`

Для теста FT-8 (страница ошибки с кодом 500) в IIS обязательно `existingResponse = PassThrough` (шаг 4.8).
В PowerShell 5.1 скрипт запускается через `-Command "& '…'"`: при запуске через `-File` список этапов
`Check,Test` передаётся одной строкой и отклоняется проверкой параметра `-Steps`.

Скрипт выполняет шаги 1–6 автоматически и записывает журнал с результатами PASS/FAIL/BLOCKED.

1. Распакуйте архив в `C:\SchoolSkills\` (путь к проекту — `C:\SchoolSkills\practice_01_schoolskills`).
2. `Пуск` → введите `PowerShell` → правой кнопкой → `Запуск от имени администратора`.
3. Только проверка установленного ПО (ничего не меняет):
   ```powershell
   cd C:\SchoolSkills\practice_01_schoolskills
   powershell -ExecutionPolicy Bypass -Command "& '.\case_04\windows\case4_windows.ps1' -Steps Check"
   ```
   В журнале будут: версия Delphi и путь к `dcc32.exe`, экземпляр SQL Server, наличие `sqlcmd`,
   OLE DB-провайдер, состояние компонентов IIS.
4. Полный прогон — сборка, БД, IIS, тесты:
   ```powershell
   powershell -ExecutionPolicy Bypass -Command "& '.\case_04\windows\case4_windows.ps1'"
   ```
5. **Delphi Community Edition не содержит компилятора командной строки** (`dcc32.exe`).
   Тогда соберите DLL в IDE (раздел 3), а остальное выполните скриптом:
   ```powershell
   powershell -ExecutionPolicy Bypass -Command "& '.\case_04\windows\case4_windows.ps1' -Steps Db,Deploy,Test -DllPath C:\SchoolSkills\practice_01_schoolskills\case_04\delphi\SchoolSkillsWeb.dll"
   ```
   Если `sqlcmd` не установлен, выполните скрипты из `case_04\sql` в SSMS (разделы 1 и 5).
6. Пришлите файл `case_04\windows\case4_windows_log.txt` — по нему заполняется таблица тестирования в отчёте.
   Рядом сохраняются ответы сервера: `response_ok.html` и `response_error.html`.

Функциональные тесты скрипта: FT-1 код 200; FT-2 `Content-Type: text/html; charset=utf-8`;
FT-3 заголовки страницы; FT-4 таблица из 3 строк БД; FT-5 кириллица без искажений;
FT-6 сортировка по названию; FT-7 при недоступной БД код 500; FT-8 страница ошибки без технических
подробностей; FT-9 после восстановления снова 200. Для FT-7/FT-8 скрипт на время меняет в ini имя базы
на несуществующее и затем возвращает исходное значение. Службу SQL Server скрипт не останавливает.

Совместимость: код использует только WebBroker и ADO (dbGo), которые есть во всех редакциях
Delphi 10.2 Tokyo и более новых (10.3, 10.4, 11, 12). Скрипт находит любую из этих версий.

## 0. Что понадобится

| Компонент | Где взять / примечание |
|---|---|
| Windows 10 или 11 (Home, Pro) | IIS есть в обеих редакциях |
| Delphi 10.2 Tokyo (или новее) | любая редакция: Community, Professional, Enterprise. Доступ к БД сделан через ADO (dbGo) — он есть во всех редакциях |
| SQL Server 2019 или 2022 **Express** | сайт Microsoft, установка «Базовая» (Basic). Имя экземпляра по умолчанию — `SQLEXPRESS` |
| SQL Server Management Studio (SSMS) | сайт Microsoft |
| Архив `practice_01_schoolskills.zip` | распаковать в `C:\SchoolSkills\` |

Ниже путь к проекту — `C:\SchoolSkills\practice_01_schoolskills`.
Все команды PowerShell выполняются **от имени администратора**.

## 1. База данных в MS SQL Server

1. Установите SQL Server Express (тип установки «Базовая»), затем SSMS.
2. Запустите SSMS. Окно подключения:
   - Server type: `Database Engine`
   - Server name: `localhost\SQLEXPRESS`
   - Authentication: `Windows Authentication`
   - (SSMS 20+) Encryption: `Optional` или отметить `Trust server certificate`
   - Connect.
3. `File → Open → File…` → `case_04\sql\schoolskills_create.sql` → `Execute` (F5).
   В окне Messages должно быть без ошибок.
4. Проверка: `New Query` →
   ```sql
   SELECT * FROM SchoolSkills.dbo.Courses;
   ```
   Ожидается 3 строки.
   **Скриншот 1:** окно SSMS с результатом запроса.
5. (Для кейса 3, по желанию) так же выполните `case_03\tourism_create.sql` и
   `case_03\tourism_test_data.sql`; в SSMS: `Tourism → Database Diagrams → New Database Diagram`,
   добавьте 5 таблиц — получится схема связей для отчёта.

## 2. Включение IIS

Вариант А — через окно компонентов:
1. `Win+R` → `optionalfeatures` → Enter.
2. Отметьте:
   - `Службы IIS → Средства управления веб-сайтом → Консоль управления IIS`
   - `Службы IIS → Службы Интернета → Компоненты разработки приложений → Расширения ISAPI`
   - `Службы IIS → Службы Интернета → Общие функции HTTP → Статическое содержимое`
3. OK, дождитесь окончания установки.

Вариант Б — одной командой PowerShell (администратор):
```powershell
Enable-WindowsOptionalFeature -Online -All -FeatureName IIS-WebServerRole, IIS-WebServer, IIS-ISAPIExtensions, IIS-ManagementConsole, IIS-StaticContent
```

Проверка: откройте в браузере `http://localhost/` — должна открыться стартовая страница IIS.

## 3. Сборка ISAPI-библиотеки в Delphi (10.2 по заданию; фактически — Delphi 13 Community Edition)

1. Распакуйте архив в `C:\SchoolSkills\`. Создайте пустую папку `C:\SchoolSkills\build`.
2. Скопируйте в `C:\SchoolSkills\build` три файла из `case_04\delphi`:
   `WebModuleUnit.pas`, `WebModuleUnit.dfm`, `CourseView.pas`.
3. Delphi 10.2: `File → New → Other…` → слева `Delphi Projects → WebBroker` →
   `Web Server Application` → OK.
4. В мастере выберите `ISAPI dynamic link library` → `Finish`
   (если мастер показывает дополнительные страницы — оставьте значения по умолчанию).
5. В `Project Manager` щёлкните правой кнопкой по модулю, созданному мастером
   (`WebModuleUnit1.pas` или `Unit1.pas`) → `Remove From Project` → на вопрос о сохранении ответьте `No`.
6. `Project → Add to Project…` → выберите `C:\SchoolSkills\build\WebModuleUnit.pas`.
   Повторите для `CourseView.pas`.
7. `File → Save Project As…` → папка `C:\SchoolSkills\build`, имя файла `SchoolSkillsWeb` → Save.
8. Откройте исходник проекта (`Project → View Source`) и сверьте с `case_04\delphi\SchoolSkillsWeb.dpr`:
   в `uses` должны быть `WebModuleUnit` и `CourseView`, а перед `Application.Run` —
   строка `Application.WebModuleClass := WebModuleClass;`.
9. В `Project Manager`: `Build Configurations` → двойной щелчок по `Release`;
   `Target Platforms` — оставьте `32-bit Windows`.
10. `Project → Build SchoolSkillsWeb` (Shift+F9). Ожидается `Build: Success` без ошибок
    (подсказки Hint допустимы).
    Готовый файл: `C:\SchoolSkills\build\Win32\Release\SchoolSkillsWeb.dll`.
    **Скриншот (по желанию):** окно Messages с успешной сборкой.

## 4. Размещение на IIS

1. Создайте папку `C:\inetpub\schoolskills`.
2. Скопируйте туда `SchoolSkillsWeb.dll` (из шага 3.10) и файл
   `case_04\delphi\SchoolSkillsWeb.ini.example`, переименовав его в **`SchoolSkillsWeb.ini`**.
   Имя ini должно совпадать с именем DLL. Если экземпляр SQL Server называется не `SQLEXPRESS`,
   исправьте в ini часть `Data Source=localhost\SQLEXPRESS`.
3. `Win+R` → `inetmgr` (Диспетчер служб IIS). Названия пунктов в русской и английской версии Windows приведены в скобках.
4. **Пул приложений:** `Пулы приложений` → `Добавить пул приложений…`:
   - Имя: `SchoolSkillsPool`
   - Версия среды CLR .NET: `Без управляемого кода`
   - Режим управляемого конвейера: `Встроенный` → OK.
   Выделите `SchoolSkillsPool` → `Дополнительные параметры…` →
   `Разрешены 32-разрядные приложения` (Enable 32-Bit Applications) = `True` → OK (DLL собрана как 32-битная).
5. **Приложение:** `Сайты → Default Web Site` → правой кнопкой → `Добавить приложение…`:
   - Псевдоним: `schoolskills`
   - Пул приложений: `SchoolSkillsPool`
   - Физический путь: `C:\inetpub\schoolskills` → OK.
6. **Разрешение ISAPI:** выделите узел сервера (имя компьютера, самый верхний) →
   `Ограничения ISAPI и CGI` (ISAPI and CGI Restrictions) → `Добавить…`:
   - Путь: `C:\inetpub\schoolskills\SchoolSkillsWeb.dll`
   - Описание: `SchoolSkills`
   - отметьте `Разрешить выполнение пути расширения` (Allow extension path to execute) → OK.
7. **Право на выполнение:** выделите приложение `schoolskills` → `Сопоставления обработчиков` (Handler Mappings) →
   справа `Изменить разрешения…` (Edit Feature Permissions…) → отметьте `Чтение`, `Сценарий`, `Выполнение` → OK.
   В списке строка `ISAPI-dll` должна стать `Включено`.
8. **Страница ошибки приложения:** выделите сервер (верхний узел) → `Редактор конфигурации` (Configuration Editor) →
   вверху `Из:` выберите `ApplicationHost.config <location path='Default Web Site/schoolskills'>`,
   раздел `system.webServer/httpErrors` → `existingResponse` = `PassThrough` → `Применить`.
   Без этого IIS заменяет ответ приложения с кодом 500 своей стандартной страницей ошибки.

Вариант через PowerShell (администратор) для шагов 4–7:
```powershell
Import-Module WebAdministration
New-WebAppPool -Name SchoolSkillsPool
Set-ItemProperty IIS:\AppPools\SchoolSkillsPool -Name managedRuntimeVersion -Value ''
Set-ItemProperty IIS:\AppPools\SchoolSkillsPool -Name enable32BitAppOnWin64 -Value $true
New-WebApplication -Site 'Default Web Site' -Name schoolskills -PhysicalPath C:\inetpub\schoolskills -ApplicationPool SchoolSkillsPool
Add-WebConfiguration -PSPath 'MACHINE/WEBROOT/APPHOST' -Filter 'system.webServer/security/isapiCgiRestriction' -Value @{path='C:\inetpub\schoolskills\SchoolSkillsWeb.dll'; allowed='True'; description='SchoolSkills'}
Set-WebConfigurationProperty -PSPath 'MACHINE/WEBROOT/APPHOST' -Location 'Default Web Site/schoolskills' -Filter 'system.webServer/handlers' -Name accessPolicy -Value 'Read,Script,Execute'
Set-WebConfigurationProperty -PSPath 'MACHINE/WEBROOT/APPHOST' -Location 'Default Web Site/schoolskills' -Filter 'system.webServer/httpErrors' -Name existingResponse -Value 'PassThrough'
```
(Эти команды не запускались в среде проверки — если какая-то выдаст ошибку, выполните шаг вручную.)

## 5. Доступ пула приложений к базе данных

В SSMS: `File → Open → File…` → `case_04\sql\grant_iis_apppool.sql` → `Execute`.
Скрипт создаёт вход `IIS APPPOOL\SchoolSkillsPool` и даёт ему **только** право `SELECT` на `dbo.Courses`.

## 6. Проверка

1. Браузер: `http://localhost/schoolskills/SchoolSkillsWeb.dll/` (с косой чертой в конце).
   Ожидается заголовок «SchoolSkills.pro», «Образовательные курсы» и таблица из 3 курсов.
   **Скриншот 3:** страница в браузере (видна адресная строка).
   **Скриншот 2:** Диспетчер IIS с приложением `schoolskills` (и/или окно `Ограничения ISAPI и CGI`).
2. Автопроверка в PowerShell:
   ```powershell
   $r = Invoke-WebRequest -UseBasicParsing 'http://localhost/schoolskills/SchoolSkillsWeb.dll/'
   $r.StatusCode                                         # ожидается 200
   $r.Content -match 'Основы программирования на Python'  # ожидается True
   ```
3. Проверка обработки ошибки подключения:
   - `Win+R` → `services.msc` → `SQL Server (SQLEXPRESS)` → `Остановить`.
   - Обновите страницу в браузере: ожидается текст «Сервис временно недоступен: нет подключения
     к базе данных» (код ответа 500), без технических подробностей.
   **Скриншот 4:** эта страница.
   - Снова запустите службу `SQL Server (SQLEXPRESS)` и убедитесь, что таблица курсов вернулась.

## 7. Если что-то не работает

| Симптом | Причина и решение |
|---|---|
| HTTP 404.2 | DLL не разрешена: шаг 4.6 (`Ограничения ISAPI и CGI`) |
| HTTP 404.3 или браузер предлагает скачать DLL | нет права `Выполнение` или выключен `ISAPI-dll`: шаг 4.7; проверьте, что компонент «Расширения ISAPI» установлен (шаг 2) |
| HTTP 500 с упоминанием загрузки модуля / «не является приложением Win32» | разрядность: для 32-битной DLL нужен `Разрешены 32-разрядные приложения = True` (шаг 4.4) |
| Страница «Сервис временно недоступен», хотя SQL Server запущен | 1) ini лежит рядом с DLL и называется `SchoolSkillsWeb.ini`; 2) верно указан `Data Source`; 3) выполнен шаг 5. Проверка строки подключения: создайте на рабочем столе пустой файл `test.udl`, откройте двойным щелчком, поставщик `Microsoft OLE DB Provider for SQL Server`, сервер `localhost\SQLEXPRESS`, «Использовать встроенную безопасность Windows NT», база `SchoolSkills` → `Проверить подключение` |
| При пересборке Delphi пишет, что DLL занята | в Диспетчере IIS: пул `SchoolSkillsPool` → `Перезапуск` (или `iisreset` в PowerShell от администратора) |
| Страница «Сервис временно недоступен», в журнале `[DBNETLIB][ConnectionOpen (Connect()).]` | у SQLOLEDB нет доступного протокола: включите TCP/IP и укажите `Data Source=127.0.0.1,1433;Network Library=DBMSSOCN;` (раздел «Включение TCP/IP») |
| Вместо «Сервис временно недоступен» — стандартная страница IIS «HTTP Error 500» | не выполнен шаг 4.8 (`existingResponse = PassThrough`) |
| Кириллица на странице искажена | исходники должны быть сохранены в UTF-8 с BOM (в архиве так и есть); не пересохраняйте их в другой кодировке |
| Ошибка шифрования / TLS при подключении | установите «Microsoft OLE DB Driver for SQL Server» и в ini замените `Provider=SQLOLEDB.1` на `Provider=MSOLEDBSQL;TrustServerCertificate=yes` |

## 8. Скриншоты в отчёт

Рисунок 1 (сборка в Delphi 13 Community Edition) уже вставлен в отчёт. Для остальных в ячейке
«Кейс-задача № 4» оставлены места, выделенные жёлтым, с готовыми подписями:

| Рисунок | Что должно быть видно |
|---|---|
| 2 | SSMS: результат `SELECT * FROM SchoolSkills.dbo.Courses` — 3 строки |
| 3 | Диспетчер IIS: приложение `SchoolSkills` в пуле `SchoolSkillsPool` (и/или «Ограничения ISAPI и CGI») |
| 4 | Браузер: `http://localhost/SchoolSkills/SchoolSkillsWeb.dll` — таблица из 3 курсов, видна адресная строка |
| 5 | Браузер: страница «Сервис временно недоступен» при недоступной базе данных |

1. Щёлкните по жёлтому тексту «[Вставить рисунок N …]», удалите его, `Вставка → Рисунки`.
2. Ширина рисунка — не больше 15 см (`Формат рисунка → Размер`).
3. Подпись под рисунком уже стоит — не меняйте нумерацию.
Эти же рисунки вставьте в `Приложение_Скриншоты_кейс_4.docx`.

## 9. Публикация кода на GitHub (без персональных данных)

Репозиторий: `https://github.com/gregorybabenko-bot/schoolskills-practice-code`; ссылки на него уже стоят в отчёте.
Пока в нём только файл README — ссылки на папки кейсов открываются только после загрузки кода.

1. Распакуйте `Исходный_код_SchoolSkills.zip` (это содержимое папки `submission\github_upload`) в отдельную папку.
2. Выполните в этой папке две проверочные команды из раздела «Проверочные команды» — обе должны вернуть пустой результат.
3. По желанию добавьте `SchoolSkillsWeb.dproj` из `case_04\delphi` (в нём нет паролей); файлы `.ini`, `.dll`,
   `error.txt` и `case4_windows_log.txt` не добавляйте.
4. На странице репозитория: `Add file → Upload files` → перетащите **содержимое** папки
   (папки `case_01` … `tests` и файлы) → `Commit changes`.
5. Откройте `https://github.com/gregorybabenko-bot/schoolskills-practice-code/tree/main/case_04` — должна открыться папка.

## 10. Перед загрузкой в ЭИОС

1. `1_Индивидуальное_задание.docx` — дата получения заполнена; поставьте электронную подпись.
2. `2_Отчет_о_прохождении_практики.docx` — вставлены скриншоты (п. 8), код загружен на GitHub (п. 9);
   электронная подпись на титульном листе и в строке «Дата: 09.08.2024».
3. `3_Аттестационный_лист.docx` — без изменений (отметки, баллы и подпись — руководитель практики).
4. Прикрепите три файла в поле «Ответ».
