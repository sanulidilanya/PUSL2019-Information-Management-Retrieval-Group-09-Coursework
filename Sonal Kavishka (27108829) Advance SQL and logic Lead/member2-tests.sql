-- Member 2 - tests for the triggers, functions, views and procedures
-- adds its own small test data inside a transaction and rolls it all back at the end,
-- so nothing is left in the database. run the whole file at once (F5).

USE AIFreelancerPlatform;
GO

SET NOCOUNT ON;
BEGIN TRANSACTION;

DECLARE @client BIGINT, @free1 BIGINT, @free2 BIGINT;
DECLARE @cat INT, @skill_ml INT, @skill_nlp INT;
DECLARE @project BIGINT, @prop1 BIGINT, @prop2 BIGINT, @assign BIGINT;

-- test users
INSERT INTO dbo.UserAccount (email, password_hash, f_name, l_name)
VALUES (N'test.client@mail.com', N'hash1', N'Nimal', N'Perera');
SET @client = SCOPE_IDENTITY();
INSERT INTO dbo.Client (client_id, client_type) VALUES (@client, N'Individual');

INSERT INTO dbo.UserAccount (email, password_hash, f_name, l_name)
VALUES (N'test.free1@mail.com', N'hash2', N'Kasun', N'Silva');
SET @free1 = SCOPE_IDENTITY();
INSERT INTO dbo.Freelancer (freelancer_id, display_name, professional_title, hourly_rate)
VALUES (@free1, N'Kasun S', N'ML Engineer', 25.00);

INSERT INTO dbo.UserAccount (email, password_hash, f_name, l_name)
VALUES (N'test.free2@mail.com', N'hash3', N'Dilini', N'Fernando');
SET @free2 = SCOPE_IDENTITY();
INSERT INTO dbo.Freelancer (freelancer_id, display_name, professional_title, hourly_rate)
VALUES (@free2, N'Dilini F', N'Data Scientist', 20.00);

-- skills
INSERT INTO dbo.AICategory (category_name, category_type) VALUES (N'Test Category', N'Skill');
SET @cat = SCOPE_IDENTITY();
INSERT INTO dbo.AISkill (category_id, skill_name) VALUES (@cat, N'Machine Learning');
SET @skill_ml = SCOPE_IDENTITY();
INSERT INTO dbo.AISkill (category_id, skill_name) VALUES (@cat, N'Natural Language Processing');
SET @skill_nlp = SCOPE_IDENTITY();

INSERT INTO dbo.FreelancerSkill (freelancer_id, skill_id, proficiency_level, years_experience)
VALUES (@free1, @skill_ml, N'Expert', 5),
       (@free2, @skill_ml, N'Intermediate', 2),
       (@free2, @skill_nlp, N'Advanced', 3);


PRINT 'UDF 1: fn_CalculateServiceFee';
SELECT dbo.fn_CalculateServiceFee(1000.00) AS fee_for_1000,
       dbo.fn_CalculateServiceFee(250.50)  AS fee_for_250_50,
       dbo.fn_CalculateServiceFee(0)       AS fee_for_0;


PRINT 'SP 1: sp_RegisterProjectWithSkills';
DECLARE @skill_list NVARCHAR(100) = CAST(@skill_ml AS NVARCHAR(20)) + N',' + CAST(@skill_nlp AS NVARCHAR(20));

EXEC dbo.sp_RegisterProjectWithSkills
    @client_id = @client,
    @project_title = N'Chatbot for customer support',
    @project_description = N'Build a chatbot that answers customer questions.',
    @skill_ids = @skill_list,
    @budget_min = 500,
    @budget_max = 1500,
    @deadline = '2027-01-31',
    @new_project_id = @project OUTPUT;


PRINT 'SP 2: sp_FindFreelancersBySkill';
EXEC dbo.sp_FindFreelancersBySkill @skill_name = N'Machine', @minimum_proficiency = N'Beginner';
EXEC dbo.sp_FindFreelancersBySkill @skill_name = N'Machine', @minimum_proficiency = N'Advanced';


-- two freelancers send proposals
INSERT INTO dbo.Proposal (project_id, freelancer_id, cover_letter, proposed_amount, estimated_days)
VALUES (@project, @free1, N'I have built chatbots before.', 1000.00, 20);
SET @prop1 = SCOPE_IDENTITY();
INSERT INTO dbo.Proposal (project_id, freelancer_id, cover_letter, proposed_amount, estimated_days)
VALUES (@project, @free2, N'I can do this in 3 weeks.', 900.00, 21);
SET @prop2 = SCOPE_IDENTITY();

PRINT 'TRIGGER 1: before assignment';
SELECT project_id, project_status FROM dbo.Project WHERE project_id = @project;
SELECT proposal_id, freelancer_id, proposal_status FROM dbo.Proposal WHERE project_id = @project;

INSERT INTO dbo.Assignment (proposal_id, start_date, expected_end_date, agreed_amount)
VALUES (@prop1, '2026-12-10', '2026-12-30', 1000.00);
SET @assign = SCOPE_IDENTITY();

PRINT 'TRIGGER 1: after assignment';
SELECT project_id, project_status FROM dbo.Project WHERE project_id = @project;
SELECT proposal_id, freelancer_id, proposal_status FROM dbo.Proposal WHERE project_id = @project;


PRINT 'TRIGGER 2: half payment';
INSERT INTO dbo.Payment (assignment_id, amount, payment_date, payment_method, payment_status, transaction_reference)
VALUES (@assign, 500.00, '2026-12-15', N'CARD', N'PAID', N'TEST-TXN-001');

SELECT assignment_id, assignment_status, completed_at FROM dbo.Assignment WHERE assignment_id = @assign;
SELECT project_id, project_status FROM dbo.Project WHERE project_id = @project;

PRINT 'TRIGGER 2: final payment';
INSERT INTO dbo.Payment (assignment_id, amount, payment_date, payment_method, payment_status, transaction_reference)
VALUES (@assign, 500.00, '2026-12-30', N'BANK_TRANSFER', N'PAID', N'TEST-TXN-002');

SELECT assignment_id, assignment_status, completed_at FROM dbo.Assignment WHERE assignment_id = @assign;
SELECT project_id, project_status FROM dbo.Project WHERE project_id = @project;


-- client reviews the freelancer
INSERT INTO dbo.Review (assignment_id, reviewer_user_id, reviewee_user_id, review_direction, rating, review_comment)
VALUES (@assign, @client, @free1, N'CLIENT_TO_FREELANCER', 4, N'Good work, delivered on time.');

PRINT 'UDF 2: fn_FreelancerAverageRating';
SELECT dbo.fn_FreelancerAverageRating(@free1) AS kasun_rating,
       dbo.fn_FreelancerAverageRating(@free2) AS dilini_rating;


PRINT 'VIEW 1: vw_FreelancerProjectSummary';
SELECT * FROM dbo.vw_FreelancerProjectSummary
WHERE freelancer_id IN (@free1, @free2);

PRINT 'VIEW 2: vw_ClientProjectPaymentSummary';
SELECT * FROM dbo.vw_ClientProjectPaymentSummary
WHERE client_id = @client;


PRINT 'SP 3: sp_RevenueReport';
EXEC dbo.sp_RevenueReport @start_date = '2026-12-01', @end_date = '2026-12-31';


-- this one should fail: assignment is already fully paid.
-- the trigger rolls back, which also removes all the test data above.
PRINT 'TRIGGER 2: overpayment (should fail)';
BEGIN TRY
    INSERT INTO dbo.Payment (assignment_id, amount, payment_date, payment_method, payment_status)
    VALUES (@assign, 100.00, '2026-12-31', N'CARD', N'PAID');
    PRINT 'Overpayment was allowed - trigger not working';
END TRY
BEGIN CATCH
    PRINT 'Blocked: ' + ERROR_MESSAGE();
END CATCH;

IF @@TRANCOUNT > 0
    ROLLBACK TRANSACTION;

PRINT 'done, test data removed';
GO
