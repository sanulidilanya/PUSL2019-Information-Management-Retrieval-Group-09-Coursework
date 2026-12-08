# Changes to Member 6's part (Christeen)

Her pages were PHP with MySQL and used table and column names that aren't in Sanuli's database (reviewer_type, platform_fee, milestone, Completed instead of PAID and so on). So we rebuilt them in the app with Node and SQL Server, but kept her layout and features. Her original files are still in her folder.

## Pages
- Payments (`/payments`)
  - boxes at the top for paid, pending, still to pay and fees
  - record a payment (starts as pending), then Mark paid or Failed
  - can't pay more than what's left, and Sonal's trigger stops it too
  - balances for each assignment with a little paid bar
  - payment history with the status filter like hers
  - refund is only for admin / manager
  - when the last payment goes through, the trigger marks the assignment and the project completed, the page tells you
  - freelancers get an Earnings version that only shows, with what they get after the 10% fee
- Reviews (`/reviews`)
  - write a review once the project is finished, client rates freelancer and freelancer rates client
  - 1 to 5 stars you can click, one review per person per project
  - freelancer ratings table (uses Sonal's fn_FreelancerAverageRating)
  - your reviews, about you and the ones you wrote. Admin and manager see all
- Manager dashboard (`/dashboard`, admin and manager only)
  - boxes for revenue, paid out, pending payments, average review
  - revenue by month bar chart with dates you can change, it runs Sonal's sp_RevenueReport
  - top freelancers from Sonal's vw_FreelancerProjectSummary
  - projects by status and by AI category
  - client balances from Sonal's vw_ClientProjectPaymentSummary
  - when a manager runs the report for some dates it gets saved in Sanuli's ManagerReport table, and shows under Reports run

## Fixed from her version
- platform_fee column doesn't exist, the fee comes from Sonal's fn_CalculateServiceFee (10%)
- milestone column doesn't exist, so it's gone
- statuses and methods now match the database (PENDING, PAID, FAILED, REFUNDED and CARD, BANK_TRANSFER, WALLET, OTHER)
- reviews now save who wrote it and who it's about, like the table needs
- anyone could pay or review anything, now you only see your own assignments
- her dashboard needed the view and procedure names typed in at the top, now it uses Sonal's real ones

## Sample data (`sql/member6_sample_data.sql`)
- 13 payments and 10 reviews for assignments 1-10
- finished projects are fully paid, the rest are part paid, one pending, one failed, one refunded
- reviews both ways for the 5 finished projects

## Manager, ManagerReport, Dispute, AdminAuditLog
- `sql/member6_manager_sample_data.sql`
  - 10 managers (user 22 and 32-40) in different departments
  - 10 manager reports, every report type and the periods line up
  - 10 disputes on assignments 1-10, each raised by the client or freelancer on that job, mix of open, under review, escalated, resolved and rejected. Resolved and rejected ones have a resolved date like the table needs
  - 12 audit log rows by the admins, each points at a real dispute, payment, project, review or user
- Her original sample data didn't match Sanuli's tables (platform_fee, milestone, reviewer_type, comment and review_date columns don't exist, and values like Completed, Stripe, PayPal aren't allowed). The files in this folder are the ones to use.

## Disputes page (`/disputes`)
- clients and freelancers can raise a dispute on one of their own jobs, pick a reason and say what happened. You can't open a second one on the same job while the first is still open
- there's a Report a problem link next to every job on the tracking page that opens this with the job already picked
- admins see all disputes with counts at the top (open, under review, escalated, closed)
- admin buttons: Take it (puts their name on it), Escalate, Resolve or Reject. Resolve and Reject need a short note saying what was decided, and the resolved date gets filled in
- managers can see everything but can't change anything

## Audit log page (`/audit`)
- everything the admins did, newest first, filter by table or by admin
- dispute and freelancer rows link to the record

## Admin actions now go in the audit log
- taking, escalating, resolving and rejecting a dispute
- marking a payment paid or failed and refunding it (when an admin does it)
- adding an admin (Apsara's page)

## Dashboard
- buttons at the top for tracking, reviews, disputes, audit log and admins
- shows how many disputes are still open

New files: `routes/disputes.js`, `routes/audit.js`, `utils/audit.js`, `views/disputes.ejs`, `views/audit.ejs`
Changed: `routes/payments.js`, `routes/dashboard.js`, `views/dashboard.ejs`
