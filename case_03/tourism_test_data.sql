-- Тестовые записи для БД «Туризм»
USE Tourism;
GO
INSERT INTO Countries (CountryName) VALUES (N'Россия'), (N'Турция'), (N'Египет');
INSERT INTO Services (ServiceName) VALUES (N'Пляжный отдых'), (N'Экскурсионный тур');
INSERT INTO Clients (FullName, Phone) VALUES (N'Иванов Иван Иванович', N'+79000000001'),
                                             (N'Петрова Анна Сергеевна', N'+79000000002');
INSERT INTO Managers (FullName) VALUES (N'Сидоров Пётр Алексеевич');
INSERT INTO Orders (OrderDate, StartDate, Days, Price, CountryID, ServiceID, ClientID, ManagerID)
VALUES ('2024-07-01', '2024-07-15', 7, 85000.00, 2, 1, 1, 1),
       ('2024-07-03', '2024-08-01', 5, 42000.00, 1, 2, 2, 1);
GO
