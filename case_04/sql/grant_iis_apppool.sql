-- Доступ веб-приложения к БД от имени пула приложений IIS (Windows-аутентификация).
-- Выполнить в SSMS после schoolskills_create.sql. Имя пула — SchoolSkillsPool.
USE master;
GO
IF SUSER_ID(N'IIS APPPOOL\SchoolSkillsPool') IS NULL
    CREATE LOGIN [IIS APPPOOL\SchoolSkillsPool] FROM WINDOWS;
GO
USE SchoolSkills;
GO
IF USER_ID(N'IIS APPPOOL\SchoolSkillsPool') IS NULL
    CREATE USER [IIS APPPOOL\SchoolSkillsPool] FOR LOGIN [IIS APPPOOL\SchoolSkillsPool];
GRANT SELECT ON dbo.Courses TO [IIS APPPOOL\SchoolSkillsPool];   -- только чтение
GO
