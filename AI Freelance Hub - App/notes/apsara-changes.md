# Changes to Member 4's part (Apsara)

Her browse and post pages are moved into the app, same filters and same form fields, with the new design.

## Bugs fixed
- Category filter crashed because the query used `s.cat_id`, the column is `category_id`.
- Anyone could post a project for any client from the dropdown. Now you have to be logged in as a client and it's posted as you.
- Anyone could set any project to any status, even COMPLETED or IN_PROGRESS without a freelancer. Now only the owner can change it, only to Open, Draft, On hold or Cancelled, and only before a freelancer is assigned. After that tracking and payments take care of it.
- No checks on the form. Now it checks the title, description, budgets (max can't be less than min), deadline not in the past and at least one skill.
- Her own db.js had a username and password typed in. Now it uses the shared connection.
- Budget showed $0 - $0 when it was empty, now it says Budget not set.
- Individual clients showed as "Individual Client", now it shows their name.

## Changes
- Posting a project now runs Sonal's `sp_RegisterProjectWithSkills` (the brief asks for this). It saves the project and its skills together.
- Drafts only show to the client who made them.
- Cancelling a project also rejects the proposals that were still waiting.
- Freelancers get a Send proposal button on open projects, it goes to Menaka's page.
- Clients get a My projects view, and a button showing how many proposals are waiting.

## Sample data
- `sql/member4_project_sample_data.sql` - 14 projects with required skills. If she has her own data, keep the ids 1-14 so the proposals still line up.

## Admin table
- `sql/member4_admin_sample_data.sql` - 10 admins (user 21 and 23-31) with staff references ADM-001 to ADM-010. Checked against Sanuli's tables.

## Admins page (`/admins`)
- list of all admins with their staff ref, email, how many disputes they handled, how many actions they did and when they were last active
- the actions number links to the audit log for that admin
- an admin can add another admin (name, email, staff ref, password). The staff ref box fills in the next free one, like ADM-011
- adding an admin saves the user account and the Admin row together, so you never get half an account
- managers can see the list but can't add anyone
- adding an admin also writes a row in the audit log

New files: `routes/admins.js`, `views/admins.ejs`
