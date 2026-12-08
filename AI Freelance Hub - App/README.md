# AI Freelance Hub

PUSL2019 Group 9 coursework. One app with everyone's modules.

## Run it
1. `npm install`
2. Check `.env` matches your SQL Server (see README.local.md for the SQL login setup)
3. `npm start` and open http://localhost:3000

## Database order
Everything is in the `sql` folder. The quick way is to open `AIFreelancerPlatform_full.sql` in SSMS and run it once, it has all of the files below in the right order. Or run them one by one:
1. `create_tables.sql` (Sanuli's tables)
2. `member2_advanced_sql.sql` (Sonal's triggers, functions, views, procedures)
3. `insert_sample_data.sql` (users, freelancers, clients, skills, services)
4. `member4_admin_sample_data.sql` (admins)
5. `member4_project_sample_data.sql` (projects)
6. `member5_sample_data.sql` (proposals and assignments)
7. `member6_sample_data.sql` (payments and reviews)
8. `member6_manager_sample_data.sql` (managers, manager reports, disputes, admin audit log)
Then run `setup_webapp_login.sql` to make the login the app uses, and `npm run seed:passwords` - every account's password becomes `Demo@1234`

`member2_tests.sql` tests the triggers, functions, views and procedures. Run it after the data, it adds its own rows and removes them at the end.

Logins to try: `kasun.perera@aihub.lk` (freelancer), `ops@lankafintech.lk` (client), `manager@aihub.lk` (manager), `admin@aihub.lk` (admin).

## Who did what
| Part | Member | Pages |
|---|---|---|
| Database design | Sanuli | |
| Triggers, functions, views, procedures | Sonal | used when posting a project, accepting a proposal, on payments and the dashboard |
| Login, profiles, skills, services | Onadi | /register, /login, /profile, /skills, /services, /freelancers |
| Projects, admins | Apsara | /projects, /projects/new, /admins |
| Proposals and tracking | Menaka | /proposals/new, /proposals/mine, /proposals/received, /tracking |
| Payments, reviews, managers, reports, disputes, audit log | Christeen | /payments, /reviews, /dashboard, /disputes, /audit |

What we changed in each part is in the `notes` folder.
