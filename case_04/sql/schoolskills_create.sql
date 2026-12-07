-- Кейс-задача № 4. База данных веб-приложения SchoolSkills.pro (MS SQL Server)
IF DB_ID(N'SchoolSkills') IS NULL CREATE DATABASE SchoolSkills;
GO
USE SchoolSkills;
GO
-- Скрипт можно запускать повторно: таблица и данные создаются только один раз
IF OBJECT_ID(N'dbo.Courses', N'U') IS NULL
CREATE TABLE dbo.Courses (
    CourseID    INT IDENTITY(1,1) PRIMARY KEY,
    Title       NVARCHAR(200) NOT NULL,
    Subject     NVARCHAR(100) NOT NULL,
    Grade       INT           NOT NULL CHECK (Grade BETWEEN 1 AND 11),
    Hours       INT           NOT NULL CHECK (Hours > 0)
);
GO
IF NOT EXISTS (SELECT 1 FROM dbo.Courses)
INSERT INTO dbo.Courses (Title, Subject, Grade, Hours) VALUES
 (N'Подготовка к ОГЭ по математике', N'Математика', 9, 64),
 (N'Русский язык: орфография и пунктуация', N'Русский язык', 7, 32),
 (N'Основы программирования на Python', N'Информатика', 8, 48);
GO
-- Пользователь только для чтения (принцип минимальных привилегий).
-- Пароль задаётся администратором при развёртывании, в скрипте не хранится.
-- CREATE LOGIN schoolskills_web WITH PASSWORD = N'<задать при развёртывании>';
-- CREATE USER schoolskills_web FOR LOGIN schoolskills_web;
-- GRANT SELECT ON dbo.Courses TO schoolskills_web;
