# Setup

You need Node.js and SQL Server (Express is fine).

1. `npm install`
2. Copy `.env.example` to `.env` and put in your SQL Server details. Don't push `.env` to GitHub.
3. In SSMS turn on SQL Server login: right click the server > Properties > Security > "SQL Server and Windows Authentication mode", then restart SQL Server.
4. Make the login the app uses:
   ```sql
   CREATE LOGIN webapp WITH PASSWORD = 'ChangeMe#123', CHECK_POLICY = OFF;
   USE AIFreelancerPlatform;
   CREATE USER webapp FOR LOGIN webapp;
   ALTER ROLE db_datareader ADD MEMBER webapp;
   ALTER ROLE db_datawriter ADD MEMBER webapp;
   GRANT EXECUTE TO webapp;
   ```
   The last line is needed so the app can run the stored procedures.
5. In SQL Server Configuration Manager turn on TCP/IP for your instance. If you use SQLEXPRESS also start the SQL Server Browser service. Restart SQL Server after.
6. Run Sanuli's create tables script, then `sql/insert_sample_data.sql`, then `npm run seed:passwords` so every sample account has the password `Demo@1234`.
7. `npm start` and go to http://localhost:3000

If a page says it can't connect to localhost\SQLEXPRESS, check step 5. If you're not on SQLEXPRESS, empty `DB_INSTANCE` in `.env` and set `DB_PORT=1433`.
