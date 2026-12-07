-- Кейс-задача № 3. База данных «Туризм» (Microsoft SQL Server, T-SQL)
-- 4 таблицы-справочника + 1 таблица переменной информации = 5 таблиц.
IF DB_ID(N'Tourism') IS NULL CREATE DATABASE Tourism;
GO
USE Tourism;
GO

-- Справочник 1. Страны
CREATE TABLE Countries (
    CountryID   INT IDENTITY(1,1) PRIMARY KEY,
    CountryName NVARCHAR(100) NOT NULL UNIQUE
);

-- Справочник 2. Перечень предоставляемых услуг (виды туров)
CREATE TABLE Services (
    ServiceID   INT IDENTITY(1,1) PRIMARY KEY,
    ServiceName NVARCHAR(100) NOT NULL UNIQUE
);

-- Справочник 3. Клиенты
CREATE TABLE Clients (
    ClientID INT IDENTITY(1,1) PRIMARY KEY,
    FullName NVARCHAR(150) NOT NULL,
    Phone    NVARCHAR(20)  NOT NULL
);

-- Справочник 4. Менеджеры
CREATE TABLE Managers (
    ManagerID INT IDENTITY(1,1) PRIMARY KEY,
    FullName  NVARCHAR(150) NOT NULL
);

-- Таблица переменной информации. Заказы туров
CREATE TABLE Orders (
    OrderID   INT IDENTITY(1,1) PRIMARY KEY,
    OrderDate DATE          NOT NULL,
    StartDate DATE          NOT NULL,
    Days      INT           NOT NULL CHECK (Days > 0),
    Price     DECIMAL(10,2) NOT NULL CHECK (Price >= 0),
    CountryID INT NOT NULL REFERENCES Countries(CountryID),
    ServiceID INT NOT NULL REFERENCES Services(ServiceID),
    ClientID  INT NOT NULL REFERENCES Clients(ClientID),
    ManagerID INT NOT NULL REFERENCES Managers(ManagerID),
    CHECK (StartDate >= OrderDate)   -- тур не может начаться раньше заказа
);
GO
