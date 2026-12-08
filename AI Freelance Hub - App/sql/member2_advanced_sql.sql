-- Member 2 - triggers, functions, views and stored procedures
-- run after the CREATE TABLE script

USE AIFreelancerPlatform;
GO


-- user defined functions

-- platform service fee (10% of the amount)
CREATE OR ALTER FUNCTION dbo.fn_CalculateServiceFee (@amount DECIMAL(30,2))
RETURNS DECIMAL(30,2)
AS
BEGIN
    DECLARE @fee DECIMAL(30,2);

    IF @amount IS NULL OR @amount <= 0
        SET @fee = 0;
    ELSE
        SET @fee = ROUND(@amount * 0.10, 2);

    RETURN @fee;
END;
GO

-- average rating a freelancer got from clients (NULL if no reviews yet)
CREATE OR ALTER FUNCTION dbo.fn_FreelancerAverageRating (@freelancer_id BIGINT)
RETURNS DECIMAL(3,2)
AS
BEGIN
    DECLARE @avg_rating DECIMAL(3,2);

    SELECT @avg_rating = AVG(CAST(rating AS DECIMAL(3,2)))
    FROM dbo.Review
    WHERE reviewee_user_id = @freelancer_id
      AND review_direction = N'CLIENT_TO_FREELANCER';

    RETURN @avg_rating;
END;
GO


-- triggers

-- when a freelancer gets assigned:
-- project -> IN_PROGRESS, their proposal -> ACCEPTED, other proposals -> REJECTED
CREATE OR ALTER TRIGGER dbo.trg_Assignment_AfterInsert
ON dbo.Assignment
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE p
    SET p.proposal_status = N'ACCEPTED'
    FROM dbo.Proposal p
    JOIN inserted i ON i.proposal_id = p.proposal_id;

    UPDATE pr
    SET pr.project_status = N'IN_PROGRESS'
    FROM dbo.Project pr
    JOIN dbo.Proposal p ON p.project_id = pr.project_id
    JOIN inserted i ON i.proposal_id = p.proposal_id
    WHERE pr.project_status IN (N'DRAFT', N'OPEN', N'ON_HOLD');

    UPDATE p
    SET p.proposal_status = N'REJECTED'
    FROM dbo.Proposal p
    WHERE p.project_id IN (SELECT p2.project_id
                           FROM dbo.Proposal p2
                           JOIN inserted i ON i.proposal_id = p2.proposal_id)
      AND p.proposal_id NOT IN (SELECT proposal_id FROM inserted)
      AND p.proposal_status IN (N'SUBMITTED', N'UNDER_REVIEW');
END;
GO

-- payments:
-- stop payments going over the agreed amount,
-- once fully paid mark the assignment and project COMPLETED
CREATE OR ALTER TRIGGER dbo.trg_Payment_AfterInsertUpdate
ON dbo.Payment
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- PENDING and PAID both count towards the total
    IF EXISTS (
        SELECT pay.assignment_id
        FROM dbo.Payment pay
        JOIN dbo.Assignment a ON a.assignment_id = pay.assignment_id
        WHERE pay.assignment_id IN (SELECT assignment_id FROM inserted)
          AND pay.payment_status IN (N'PENDING', N'PAID')
        GROUP BY pay.assignment_id, a.agreed_amount
        HAVING SUM(pay.amount) > a.agreed_amount
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50001, N'Payment total is more than the agreed amount for this assignment.', 1;
    END;

    -- fully paid assignments
    DECLARE @paid TABLE (assignment_id BIGINT PRIMARY KEY);

    INSERT INTO @paid (assignment_id)
    SELECT pay.assignment_id
    FROM dbo.Payment pay
    JOIN dbo.Assignment a ON a.assignment_id = pay.assignment_id
    WHERE pay.assignment_id IN (SELECT assignment_id FROM inserted)
      AND pay.payment_status = N'PAID'
    GROUP BY pay.assignment_id, a.agreed_amount
    HAVING SUM(pay.amount) >= a.agreed_amount;

    UPDATE a
    SET a.assignment_status = N'COMPLETED',
        a.completed_at = ISNULL(a.completed_at, SYSDATETIME())
    FROM dbo.Assignment a
    JOIN @paid pd ON pd.assignment_id = a.assignment_id;

    UPDATE pr
    SET pr.project_status = N'COMPLETED'
    FROM dbo.Project pr
    JOIN dbo.Proposal p ON p.project_id = pr.project_id
    JOIN dbo.Assignment a ON a.proposal_id = p.proposal_id
    JOIN @paid pd ON pd.assignment_id = a.assignment_id;
END;
GO


-- views

-- one row per freelancer
CREATE OR ALTER VIEW dbo.vw_FreelancerProjectSummary
AS
SELECT
    f.freelancer_id,
    f.display_name,
    f.professional_title,
    f.availability_status,
    COUNT(a.assignment_id) AS total_assignments,
    SUM(CASE WHEN a.assignment_status = N'COMPLETED' THEN 1 ELSE 0 END) AS completed_assignments,
    SUM(CASE WHEN a.assignment_status IN (N'NOT_STARTED', N'IN_PROGRESS') THEN 1 ELSE 0 END) AS active_assignments,
    ISNULL(SUM(pay.total_paid), 0) AS total_earned,
    dbo.fn_FreelancerAverageRating(f.freelancer_id) AS average_rating
FROM dbo.Freelancer f
LEFT JOIN dbo.Proposal p ON p.freelancer_id = f.freelancer_id
LEFT JOIN dbo.Assignment a ON a.proposal_id = p.proposal_id
LEFT JOIN (
    SELECT assignment_id, SUM(amount) AS total_paid
    FROM dbo.Payment
    WHERE payment_status = N'PAID'
    GROUP BY assignment_id
) pay ON pay.assignment_id = a.assignment_id
GROUP BY f.freelancer_id, f.display_name, f.professional_title, f.availability_status;
GO

-- one row per client project, with payments and what is still owed
CREATE OR ALTER VIEW dbo.vw_ClientProjectPaymentSummary
AS
SELECT
    c.client_id,
    u.f_name + N' ' + u.l_name AS client_name,
    c.client_type,
    c.organization_name,
    pr.project_id,
    pr.project_title,
    pr.project_status,
    fr.display_name AS freelancer_name,
    a.agreed_amount,
    ISNULL(pay.total_paid, 0) AS total_paid,
    a.agreed_amount - ISNULL(pay.total_paid, 0) AS balance_due,
    dbo.fn_CalculateServiceFee(a.agreed_amount) AS service_fee
FROM dbo.Client c
JOIN dbo.UserAccount u ON u.user_id = c.client_id
JOIN dbo.Project pr ON pr.client_id = c.client_id
LEFT JOIN dbo.Proposal p ON p.project_id = pr.project_id
                        AND p.proposal_status = N'ACCEPTED'
LEFT JOIN dbo.Assignment a ON a.proposal_id = p.proposal_id
LEFT JOIN dbo.Freelancer fr ON fr.freelancer_id = p.freelancer_id
LEFT JOIN (
    SELECT assignment_id, SUM(amount) AS total_paid
    FROM dbo.Payment
    WHERE payment_status = N'PAID'
    GROUP BY assignment_id
) pay ON pay.assignment_id = a.assignment_id;
GO


-- stored procedures

-- create a project and its required skills together
-- @skill_ids is a list like '1,4,7'
-- status can be OPEN or DRAFT, level can be MUST_HAVE or PREFERRED
CREATE OR ALTER PROCEDURE dbo.sp_RegisterProjectWithSkills
    @client_id           BIGINT,
    @project_title       NVARCHAR(200),
    @project_description NVARCHAR(MAX),
    @skill_ids           NVARCHAR(1000),
    @budget_min          DECIMAL(12,2) = NULL,
    @budget_max          DECIMAL(12,2) = NULL,
    @deadline            DATE = NULL,
    @minimum_proficiency NVARCHAR(100) = N'INTERMEDIATE',
    @requirement_level   NVARCHAR(100) = N'MUST_HAVE',
    @project_status      NVARCHAR(20) = N'OPEN',
    @new_project_id      BIGINT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Client WHERE client_id = @client_id)
        THROW 50010, N'Client does not exist.', 1;

    IF @project_status NOT IN (N'OPEN', N'DRAFT')
        THROW 50013, N'A new project can only be OPEN or DRAFT.', 1;

    DECLARE @skills TABLE (skill_id INT PRIMARY KEY);

    INSERT INTO @skills (skill_id)
    SELECT DISTINCT TRY_CAST(LTRIM(RTRIM(value)) AS INT)
    FROM STRING_SPLIT(@skill_ids, N',')
    WHERE TRY_CAST(LTRIM(RTRIM(value)) AS INT) IS NOT NULL;

    IF NOT EXISTS (SELECT 1 FROM @skills)
        THROW 50011, N'At least one skill is needed for the project.', 1;

    IF EXISTS (SELECT 1 FROM @skills s
               WHERE NOT EXISTS (SELECT 1 FROM dbo.AISkill k WHERE k.skill_id = s.skill_id))
        THROW 50012, N'One or more skill ids do not exist.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO dbo.Project (client_id, project_title, project_description,
                                 project_status, budget_min, budget_max, deadline)
        VALUES (@client_id, @project_title, @project_description,
                @project_status, @budget_min, @budget_max, @deadline);

        SET @new_project_id = CAST(SCOPE_IDENTITY() AS BIGINT);

        INSERT INTO dbo.ProjectRequirement (project_id, skill_id, requirement_level, minimum_proficiency)
        SELECT @new_project_id, skill_id, UPPER(@requirement_level), UPPER(@minimum_proficiency)
        FROM @skills;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;

    SELECT pr.project_id, pr.project_title, pr.project_status,
           k.skill_name, r.requirement_level, r.minimum_proficiency
    FROM dbo.Project pr
    JOIN dbo.ProjectRequirement r ON r.project_id = pr.project_id
    JOIN dbo.AISkill k ON k.skill_id = r.skill_id
    WHERE pr.project_id = @new_project_id;
END;
GO

-- find freelancers with a skill at or above a level
-- levels: Beginner < Intermediate < Advanced < Expert
CREATE OR ALTER PROCEDURE dbo.sp_FindFreelancersBySkill
    @skill_name          NVARCHAR(150),
    @minimum_proficiency NVARCHAR(20) = N'Beginner',
    @only_available      BIT = 1
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @min_level INT =
        CASE UPPER(@minimum_proficiency)
            WHEN N'BEGINNER'     THEN 1
            WHEN N'INTERMEDIATE' THEN 2
            WHEN N'ADVANCED'     THEN 3
            WHEN N'EXPERT'       THEN 4
        END;

    IF @min_level IS NULL
        THROW 50020, N'Proficiency must be Beginner, Intermediate, Advanced or Expert.', 1;

    SELECT
        f.freelancer_id,
        f.display_name,
        f.professional_title,
        k.skill_name,
        fs.proficiency_level,
        fs.years_experience,
        f.hourly_rate,
        f.availability_status,
        dbo.fn_FreelancerAverageRating(f.freelancer_id) AS average_rating
    FROM dbo.Freelancer f
    JOIN dbo.FreelancerSkill fs ON fs.freelancer_id = f.freelancer_id
    JOIN dbo.AISkill k ON k.skill_id = fs.skill_id
    WHERE k.skill_name LIKE N'%' + @skill_name + N'%'
      AND CASE UPPER(fs.proficiency_level)
              WHEN N'BEGINNER'     THEN 1
              WHEN N'INTERMEDIATE' THEN 2
              WHEN N'ADVANCED'     THEN 3
              WHEN N'EXPERT'       THEN 4
          END >= @min_level
      AND (@only_available = 0 OR f.availability_status = N'Available')
    ORDER BY
        CASE UPPER(fs.proficiency_level)
            WHEN N'EXPERT'       THEN 4
            WHEN N'ADVANCED'     THEN 3
            WHEN N'INTERMEDIATE' THEN 2
            ELSE 1
        END DESC,
        average_rating DESC,
        fs.years_experience DESC;
END;
GO

-- revenue between two dates, by month, plus totals
CREATE OR ALTER PROCEDURE dbo.sp_RevenueReport
    @start_date DATE,
    @end_date   DATE
AS
BEGIN
    SET NOCOUNT ON;

    IF @start_date IS NULL OR @end_date IS NULL OR @start_date > @end_date
        THROW 50030, N'Give a valid start and end date.', 1;

    SELECT
        YEAR(pay.payment_date)  AS pay_year,
        MONTH(pay.payment_date) AS pay_month,
        COUNT(*)                AS payment_count,
        SUM(pay.amount)         AS total_payments,
        SUM(dbo.fn_CalculateServiceFee(pay.amount)) AS platform_revenue
    FROM dbo.Payment pay
    WHERE pay.payment_status = N'PAID'
      AND pay.payment_date >= @start_date
      AND pay.payment_date <  DATEADD(DAY, 1, @end_date)
    GROUP BY YEAR(pay.payment_date), MONTH(pay.payment_date)
    ORDER BY pay_year, pay_month;

    SELECT
        @start_date AS period_start,
        @end_date   AS period_end,
        COUNT(*)    AS payment_count,
        ISNULL(SUM(pay.amount), 0) AS total_payments,
        ISNULL(SUM(dbo.fn_CalculateServiceFee(pay.amount)), 0) AS platform_revenue
    FROM dbo.Payment pay
    WHERE pay.payment_status = N'PAID'
      AND pay.payment_date >= @start_date
      AND pay.payment_date <  DATEADD(DAY, 1, @end_date);
END;
GO
