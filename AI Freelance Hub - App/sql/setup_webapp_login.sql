-- creates the login the website uses (matches DB_USER / DB_PASSWORD in .env)
-- run once after AIFreelancerPlatform_full.sql

USE master;
GO

IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = N'webapp')
    CREATE LOGIN webapp WITH PASSWORD = N'ChangeMe#123', CHECK_POLICY = OFF, DEFAULT_DATABASE = AIFreelancerPlatform;
ELSE
    ALTER LOGIN webapp WITH PASSWORD = N'ChangeMe#123';
GO

ALTER LOGIN webapp ENABLE;
GO

USE AIFreelancerPlatform;
GO

IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = N'webapp')
    CREATE USER webapp FOR LOGIN webapp;
GO

ALTER ROLE db_datareader ADD MEMBER webapp;
ALTER ROLE db_datawriter ADD MEMBER webapp;
GRANT EXECUTE TO webapp;
GO

PRINT 'webapp login is ready';
