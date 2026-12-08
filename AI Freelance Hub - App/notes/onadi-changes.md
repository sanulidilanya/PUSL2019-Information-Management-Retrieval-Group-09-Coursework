# Changes to Member 3's part

Small fixes so it works with the rest of the modules. Everything else is the same as before.

## Login
- Admins and managers can log in now (checks the Admin and Manager tables too).
- They go to the home page after login since they don't have a profile page.
- `requireRole` can take more than one role now, like `requireRole('admin', 'manager')`. Member 6 can use this for the dashboard.

## Profile / register
- Phone number is optional now (it's nullable in the table anyway).
- Duplicate error just says "email already registered" since phone isn't unique.
- Profile link only shows for freelancers and clients.

## Freelancer list
- Shows "Rate not set" instead of $0.00 when there's no hourly rate.

## Sample data (`sql/insert_sample_data.sql`)
- IDs are set by hand with IDENTITY_INSERT, so the freelancer/client rows always link to the right users even if the db was used before.
- Added one admin (user 21, admin@aihub.lk) and one manager (user 22, manager@aihub.lk).
- After running it, do `npm run seed:passwords` and every account is `Demo@1234`.

## Setup
- Added `GRANT EXECUTE TO webapp;` to the setup steps in README.local.md, otherwise the stored procedures won't run from the app.

## New look
- Redid the CSS. Same class names as before so other modules still work with it.
- Green theme with a light / dark button in the top right. It remembers your choice and follows the computer's setting until you pick one.
- New home page with a small animated graphic showing clients getting matched to skills, and a row of popular skills you can click.
- Freelancer cards have a letter avatar and a coloured dot for available / busy.
- Ticked skills and services get highlighted.
- Current page is underlined in the nav (added `res.locals.path` in app.js for this).
- Fonts are Bricolage Grotesque and Instrument Sans from Google Fonts. Without internet it just falls back to the normal system font.
- Animations turn off if the computer has reduce motion switched on.
- Fixed the end of style.css, the last rule was cut off.
- The same design files are also in the `New UI Design` folder so the others can use them.

New file: `public/js/theme.js` (the light / dark button).

## Errors
- The error page now shows the actual error message while testing, so it's easier to see what broke (like when it can't connect to the database). Set `NODE_ENV=production` to hide it again.

## Other
- Cut down the comments in the code files, kept only the short useful ones.

## Later
- Freelancer page now shows the star rating and the last few client reviews (from Christeen's part).
- Skills and Services are no longer in the top menu because it got too long. They're on the profile page with the Manage links.

- The Admin and Manager rows for users 21 and 22 moved out of `insert_sample_data.sql` into Apsara's and Christeen's files, since those tables are theirs. The user accounts are still here.
