# SchoolSkills.pro — учебная практика (технологическая (проектно-технологическая))

09.03.03 «Прикладная информатика», профиль «Искусственный интеллект и большие данные».

| Папка | Кейс-задача |
|---|---|
| [`case_01/`](case_01) | № 1. Сумма отрицательных элементов между максимальным и минимальным (Python) |
| [`case_02/`](case_02) | № 2. Методы базового и производного классов (Python) |
| [`case_03/`](case_03) | № 3. База данных «Туризм» (MS SQL Server, T-SQL) |
| [`case_04/`](case_04) | № 4. Анализ веб-ИС; веб-приложение Delphi WebBroker (собрано в Delphi 13 Community Edition; в задании — Delphi 10.2) + ADO + IIS + MS SQL Server |
| [`case_05/`](case_05) | № 5. Аналитический обзор решения кейс-задачи № 1 |
| [`tests/`](tests) | автотесты (unittest, Free Pascal) |

Результаты тестирования — [`TEST_RESULTS.md`](TEST_RESULTS.md).
Сборка и запуск веб-приложения в Windows — [`case_04/WINDOWS_STEPS.md`](case_04/WINDOWS_STEPS.md); автоматизация — [`case_04/windows/case4_windows.ps1`](case_04/windows/case4_windows.ps1).

## Запуск
```bash
python case_01/neg_sum.py
python case_02/users.py
pip install pymssql   # тесты кейсов 3–4 требуют MS SQL Server
export MSSQL_HOST=localhost MSSQL_USER=sa MSSQL_PASSWORD=...
tests/run_all_tests.sh
```
