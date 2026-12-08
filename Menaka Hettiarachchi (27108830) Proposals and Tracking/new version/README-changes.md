# Changes to Member 5's part (Menaka)

His old pages were plain HTML with made up data, so we redid them inside the app. Same pages and same form fields as his, just connected to the database now. His original files are still in his member folder.

## Pages
- Send a proposal (`/proposals/new`) - freelancer picks an open project (or clicks Send proposal on the Projects page) and sends a proposal (cover letter, price, days). Can't send two for the same project.
- My proposals (`/proposals/mine`) - list of their proposals with the status. Can withdraw one if the client hasn't answered yet.
- Received proposals (`/proposals/received`) - client sees the proposals for their projects, can filter by project. Accept or reject.
- Accept adds a row to Assignment and Sonal's trigger sets the project to IN_PROGRESS and rejects the other proposals. Only works while the project is still open.
- Tracking (`/tracking`) - his dashboard with the 4 boxes, numbers come from the Assignment table now. Freelancer sees their work, client sees their projects, manager sees all. Freelancer has a Start work button (Resume if on hold).

## Bugs fixed
- submit-proposal.js was missing so the form didn't do anything
- Accept was just a popup, nothing got saved
- names and numbers were typed in by hand
- every page had its own nav bar and inline styles, now they use the shared header and css

## Sample data
- before, some projects had 2 or 3 freelancers assigned, and proposal 7 was rejected but still assigned
- now there are 21 proposals and 10 assignments, one accepted proposal per project
- projects 11-14 are still open with proposals waiting, so we can show Accept in the demo
- ids are fixed so Christeen's payments can use assignments 1-10

Also added `sql/member4_project_sample_data.sql` with 14 projects because proposals need projects. Swap for Apsara's data later.

- Tracking page has a Report a problem link next to each job and a Disputes button at the top (goes to Christeen's disputes page).
