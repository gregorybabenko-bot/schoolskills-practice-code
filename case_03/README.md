# Кейс-задача № 3. База данных «Туризм»

СУБД: Microsoft SQL Server (T-SQL). Скрипты: `tourism_create.sql`, `tourism_test_data.sql`.
Тесты: `../tests/test_case03_sql.py` (10 тестов, выполнены на SQL Server 2022 в Docker).

## Состав (5 таблиц: 4 справочника + 1 таблица переменной информации)
| Таблица | Тип | Назначение | PK | FK |
|---|---|---|---|---|
| Countries | справочник | страны назначения | CountryID | — |
| Services | справочник | перечень предоставляемых услуг (пляжный тур, экскурсионный тур…) | ServiceID | — |
| Clients | справочник | клиенты турфирмы | ClientID | — |
| Managers | справочник | менеджеры, оформляющие заказы | ManagerID | — |
| Orders | переменная информация | заказы туров | OrderID | CountryID, ServiceID, ClientID, ManagerID |

## Схема
```
Countries (CountryID PK) ─┐
Services  (ServiceID PK) ─┤ 1 : N
Clients   (ClientID PK)  ─┼────────► Orders (OrderID PK,
Managers  (ManagerID PK) ─┘           OrderDate, StartDate, Days, Price,
                                      CountryID FK, ServiceID FK, ClientID FK, ManagerID FK)
```
Каждый заказ ссылается на одну страну, один вид тура, одного клиента и одного менеджера;
одна запись справочника может использоваться во многих заказах.
Дополнительно: `UNIQUE` для названий в справочниках, `CHECK (Days > 0)`, `CHECK (Price >= 0)`, `CHECK (StartDate >= OrderDate)` — тур не может начаться раньше заказа.
