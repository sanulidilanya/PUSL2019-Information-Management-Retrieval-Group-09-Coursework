# Changes to Member 2's part (Sonal)

- `sp_RegisterProjectWithSkills` takes two more optional values, `@requirement_level` (MUST_HAVE or PREFERRED) and `@project_status` (OPEN or DRAFT), because Apsara's form has those options. Both have defaults so the old calls and the test file still work.
- The app uses it when a client posts a project. The trigger on Assignment runs when a client accepts a proposal, and `fn_FreelancerAverageRating` shows on the received proposals page.
- Christeen's payments page shows fees with `fn_CalculateServiceFee`, and `trg_Payment_AfterInsertUpdate` stops overpaying and completes the project when it's fully paid.
- The manager dashboard runs `sp_RevenueReport` and shows both views.
