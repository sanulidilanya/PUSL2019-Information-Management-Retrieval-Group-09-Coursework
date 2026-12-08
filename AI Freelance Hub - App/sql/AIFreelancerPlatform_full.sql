-- AI Freelancing Platform - full database script
-- run this whole file once (F5) to create the database with all the sample data


-- ------------------------------------------------------------
-- Member 1 - tables
-- ------------------------------------------------------------

-- database creation
IF DB_ID(N'AIFreelancerPlatform') IS NULL
Begin
EXEC('create database AIFreelancerPlatform');
END;
GO

USE AIFreelancerPlatform;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- user account (superclass)
CREATE TABLE dbo.UserAccount 
(
  user_id BIGINT IDENTITY (1,1) NOT NULL,
  email   NVARCHAR (500) NOT NULL,
  password_hash NVARCHAR (300) NOT NULL, --encrypted password stored 
  f_name NVARCHAR (100) NOT NULL,
  l_name NVARCHAR (100) NOT NULL,
  phone_number NVARCHAR (50) NULL,
  created_at datetime2 (0) NULL   --automatically record date and time when user is created 
    constraint df_UserAccount_CreatedAt default (sysdatetime()), 
    constraint pk_UserAccoount primary key (user_id),
    constraint uq_UserAccount_email unique (email)
    );
    go


    --user subclasses (freelancer profile)
    CREATE TABLE dbo.Freelancer
    (
      freelancer_id BIGINT NOT NULL, --freelancer id 
      display_name NVARCHAR (200) NOT NULL,
      professional_title NVARCHAR (100) NOT NULL,
      biography NVARCHAR (1000) NULL,
      hourly_rate DECIMAL (20,2) NULL,
      portfolio_url NVARCHAR (500) NULL,
      availability_status NVARCHAR (50) not null
        constraint df_Freelancer_Availability default (N'Available'),
        constraint pk_Freelancer primary key (freelancer_id),
        constraint fk_Freelancer_UserAccount foreign key (freelancer_id) 
        references dbo.UserAccount (user_id),
        constraint ck_Freelancer_Hourly_Rate
        check (hourly_rate is null or hourly_rate >=0),
        constraint ck_Freelancer_Availability 
        check (availability_status in (N'Available', N'Busy', N'UNAVAILABLE'))
      );
      GO 

-- client 
      CREATE TABLE dbo.Client 
      ( 
        client_id BIGINT NOT NULL,
        client_type NVARCHAR (50) NOT NULL,
        organization_name NVARCHAR (200) NULL,
        website_url NVARCHAR (500) NULL,
        constraint pk_Client primary key (client_id),
        constraint fk_Client_UserAccount foreign key (client_id)
        references dbo.UserAccount(user_id),
        constraint ck_Client_Type check (client_type in(N'Individual', N'Organization')),
        --disjoint client 
        constraint ck_Client_SubtypeAttributes check
        ( 
          (client_type =N'Individual'
             and organization_name is null
             and website_url is null)
             or

             (client_type = N'Organization'
               and organization_name is not null)
        )
      );
      GO

      --Admin 
      CREATE TABLE dbo.Admin
      ( 
        admin_id BIGINT NOT NULL,
        staff_reference NVARCHAR (50) NOT NULL,
        constraint pk_Admin primary key (admin_id),
        constraint fk_Admin_UserAccount foreign key (admin_id)
        references dbo.UserAccount (user_id),
        constraint uq_Admin_staffReference unique (staff_reference)
      );
      go

      --Manager
      CREATE TABLE dbo.Manager 
      (
        manager_id BIGINT NOT NULL,
        department NVARCHAR (100) NOT NULL,
        employment_date date NULL,
        constraint pk_Manager primary key (manager_id), 
        constraint fk_Manager_UserAccount foreign key (manager_id)
        references dbo.UserAccount(user_id)
      );
      go

       --AI Category 
      CREATE TABLE dbo.AICategory 
      (  
        category_id INT IDENTITY (1,1) NOT NULL,
        category_name NVARCHAR (100) NOT NULL,
        category_type NVARCHAR (200) NOT NULL,
        description NVARCHAR (1000) NULL,
        constraint pk_AICategory primary key (category_id),
        constraint ck_AICategory_CategoryType 
        check (category_type in (N'Skill', N'Service', N'Both'))
      );
      go

      
      --AI SKILL
      CREATE TABLE dbo. AISkill
      (
         skill_id INT IDENTITY (1,1) NOT NULL,
         category_id INT NOT NULL,
         skill_name NVARCHAR (150) NOT NULL,
         description NVARCHAR (1000) NULL,
         constraint pk_AISkill primary key (skill_id),
         constraint fk_AISkill_AICategory foreign key (category_id)
         references dbo.AICategory (category_id)
      );
      go

      --AI SERVICES 
      CREATE TABLE dbo.AIService 
      (
        service_id INT IDENTITY (1,1) NOT NULL,
        category_id INT NOT NULL,
        service_name NVARCHAR (200) NOT NULL,
        description NVARCHAR (1000) NULL,
        constraint pk_AIService primary key (service_id),
        constraint fk_AIService_AICategory foreign key (category_id)
        references dbo.AICategory (category_id)
      );
      go

      --Freelancer skill 
      CREATE TABLE dbo.FreelancerSkill
      (
         freelancer_id BIGINT NOT NULL,
         skill_id INT NOT NULL,
         proficiency_level NVARCHAR (20) NOT NULL,
         years_experience DECIMAL (4,1) NOT NULL
         constraint df_FreelancerSkill_YearsExperience default (0),
         constraint pk_FreeelancerSkill primary key (freelancer_id, skill_id),
         constraint fk_FreelancerSkill_freelancer foreign key (freelancer_id)
         references dbo.Freelancer (freelancer_id),
         constraint fk_FreelancerSkill_skill foreign key (skill_id)
         references dbo.AISkill (skill_id),
         constraint ck_FRreelancerSkill_Proficiency
         check (proficiency_level in (N'Beginner', N'Intermediate', N'Advanced', N'Expert')),
         constraint ck_FreelancerSkill_YearsExperience 
         check (years_experience >= 0 and years_experience <=70) 
       );
         go

--Freelancer services 
          CREATE TABLE dbo.FreelancerService
        (
            freelancer_id BIGINT NOT NULL,
            service_id    INT NOT NULL,
            base_rate     DECIMAL(12,2) NOT NULL,
            CONSTRAINT PK_FreelancerService PRIMARY KEY (freelancer_id, service_id),
            CONSTRAINT FK_FreelancerService_Freelancer FOREIGN KEY (freelancer_id)
                REFERENCES dbo.Freelancer(freelancer_id),
            CONSTRAINT FK_FreelancerService_Service FOREIGN KEY (service_id)
                REFERENCES dbo.AIService(service_id),
            CONSTRAINT CK_FreelancerService_BaseRate CHECK (base_rate >= 0)
        );
        GO

 --Project
CREATE TABLE dbo.Project
(
    project_id      BIGINT IDENTITY(1,1) NOT NULL,
    client_id       BIGINT NOT NULL,
    project_title   NVARCHAR(200) NOT NULL,
    project_description NVARCHAR(MAX) NOT NULL,
    posted_at       DATETIME2(0) NOT NULL
        CONSTRAINT DF_Project_PostedAt DEFAULT (SYSDATETIME()),
    project_status  NVARCHAR(20) NOT NULL
        CONSTRAINT DF_Project_Status DEFAULT (N'DRAFT'),
    budget_min      DECIMAL(12,2) NULL,
    budget_max      DECIMAL(12,2) NULL,
    deadline        DATE NULL,
    CONSTRAINT PK_Project PRIMARY KEY (project_id),
    CONSTRAINT UQ_Project_ProjectClient UNIQUE (project_id, client_id),
    CONSTRAINT FK_Project_Client FOREIGN KEY (client_id)
        REFERENCES dbo.Client(client_id),
    CONSTRAINT CK_Project_Status
        CHECK (project_status IN (N'DRAFT', N'OPEN', N'IN_PROGRESS', N'COMPLETED', N'CANCELLED', N'ON_HOLD')),
    CONSTRAINT CK_Project_BudgetMin CHECK (budget_min IS NULL OR budget_min >= 0),
    CONSTRAINT CK_Project_BudgetMax CHECK (budget_max IS NULL OR budget_max >= 0),
    CONSTRAINT CK_Project_BudgetRange
        CHECK (budget_min IS NULL OR budget_max IS NULL OR budget_max >= budget_min)
);
GO


--Project skill requirements

CREATE TABLE dbo.ProjectRequirement
(
    project_id          BIGINT NOT NULL,
    skill_id            INT NOT NULL,
    requirement_level   NVARCHAR(100) NOT NULL
        CONSTRAINT DF_ProjectRequirement_Level DEFAULT (N'MUST_HAVE'),
    minimum_proficiency NVARCHAR(100) NOT NULL
        CONSTRAINT DF_ProjectRequirement_Proficiency DEFAULT (N'INTERMEDIATE'),
    CONSTRAINT PK_ProjectRequirement PRIMARY KEY (project_id, skill_id),
    CONSTRAINT FK_ProjectRequirement_Project FOREIGN KEY (project_id)
        REFERENCES dbo.Project(project_id),
    CONSTRAINT FK_ProjectRequirement_Skill FOREIGN KEY (skill_id)
        REFERENCES dbo.AISkill(skill_id),
    CONSTRAINT CK_ProjectRequirement_Level
        CHECK (requirement_level IN (N'MUST_HAVE', N'PREFERRED')),
    CONSTRAINT CK_ProjectRequirement_Proficiency
        CHECK (minimum_proficiency IN (N'BEGINNER', N'INTERMEDIATE', N'ADVANCED', N'EXPERT'))
);
GO

--Proposal 
CREATE TABLE dbo.Proposal
(
    proposal_id     BIGINT IDENTITY(1,1) NOT NULL,
    project_id      BIGINT NOT NULL,
    freelancer_id   BIGINT NOT NULL,
    submitted_at    DATETIME2(0) NOT NULL
        CONSTRAINT DF_Proposal_SubmittedAt DEFAULT (SYSDATETIME()),
    cover_letter    NVARCHAR(2000) NOT NULL,
    proposed_amount DECIMAL(30,2) NOT NULL,
    estimated_days  INT NOT NULL,
    proposal_status NVARCHAR(50) NOT NULL
        CONSTRAINT DF_Proposal_Status DEFAULT (N'SUBMITTED'),
    CONSTRAINT PK_Proposal PRIMARY KEY (proposal_id),
    CONSTRAINT UQ_Proposal_ProjectFreelancer UNIQUE (project_id, freelancer_id),
    CONSTRAINT FK_Proposal_Project FOREIGN KEY (project_id)
        REFERENCES dbo.Project(project_id),
    CONSTRAINT FK_Proposal_Freelancer FOREIGN KEY (freelancer_id)
        REFERENCES dbo.Freelancer(freelancer_id),
    CONSTRAINT CK_Proposal_ProposedAmount CHECK (proposed_amount > 0),
    CONSTRAINT CK_Proposal_EstimatedDays CHECK (estimated_days > 0),
    CONSTRAINT CK_Proposal_Status
        CHECK (proposal_status IN (N'SUBMITTED', N'UNDER_REVIEW', N'ACCEPTED', N'REJECTED', N'WITHDRAWN'))
);
GO

--Project Assignment 
CREATE TABLE dbo.Assignment
(
    assignment_id      BIGINT IDENTITY(1,1) NOT NULL,
    proposal_id        BIGINT NOT NULL,
    assigned_at        DATETIME2(0) NOT NULL
        CONSTRAINT DF_Assignment_AssignedAt DEFAULT (SYSDATETIME()),
    start_date         DATE NULL,
    expected_end_date  DATE NULL,
    completed_at       DATETIME2(0) NULL,
    agreed_amount      DECIMAL(30,2) NOT NULL,
    assignment_status  NVARCHAR(50) NOT NULL
        CONSTRAINT DF_Assignment_Status DEFAULT (N'NOT_STARTED'),
    CONSTRAINT PK_Assignment PRIMARY KEY (assignment_id),
    CONSTRAINT UQ_Assignment_Proposal UNIQUE (proposal_id),
    CONSTRAINT FK_Assignment_Proposal FOREIGN KEY (proposal_id)
        REFERENCES dbo.Proposal(proposal_id),
    CONSTRAINT CK_Assignment_AgreedAmount CHECK (agreed_amount > 0),
    CONSTRAINT CK_Assignment_Status
        CHECK (assignment_status IN (N'NOT_STARTED', N'IN_PROGRESS', N'COMPLETED', N'CANCELLED', N'ON_HOLD')),
    CONSTRAINT CK_Assignment_DateRange
        CHECK (start_date IS NULL OR expected_end_date IS NULL OR expected_end_date >= start_date)
);
GO

--payments 
CREATE TABLE dbo.Payment
(
    payment_id           BIGINT IDENTITY(1,1) NOT NULL,
    assignment_id        BIGINT NOT NULL,
    amount               DECIMAL(12,2) NOT NULL,
    payment_date         DATETIME2(0) NULL,
    payment_method       NVARCHAR(20) NOT NULL,
    payment_status       NVARCHAR(20) NOT NULL
        CONSTRAINT DF_Payment_Status DEFAULT (N'PENDING'),
    transaction_reference NVARCHAR(120) NULL,
    created_at           DATETIME2(0) NOT NULL
        CONSTRAINT DF_Payment_CreatedAt DEFAULT (SYSDATETIME()),
    CONSTRAINT PK_Payment PRIMARY KEY (payment_id),
    CONSTRAINT FK_Payment_Assignment FOREIGN KEY (assignment_id)
        REFERENCES dbo.Assignment(assignment_id),
    CONSTRAINT CK_Payment_Amount CHECK (amount > 0),
    CONSTRAINT CK_Payment_Method
        CHECK (payment_method IN (N'CARD', N'BANK_TRANSFER', N'WALLET', N'OTHER')),
    CONSTRAINT CK_Payment_Status
        CHECK (payment_status IN (N'PENDING', N'PAID', N'FAILED', N'REFUNDED', N'CANCELLED')),
    CONSTRAINT CK_Payment_DateForCompletedStatus
        CHECK (payment_status NOT IN (N'PAID', N'REFUNDED') OR payment_date IS NOT NULL)
);
GO


--Transsactions of the payment
CREATE UNIQUE INDEX UX_Payment_TransactionReference
    ON dbo.Payment(transaction_reference)
    WHERE transaction_reference IS NOT NULL;
GO

--review 
CREATE TABLE dbo.Review
(
    review_id          BIGINT IDENTITY(1,1) NOT NULL,
    assignment_id      BIGINT NOT NULL,
    reviewer_user_id   BIGINT NOT NULL,
    reviewee_user_id    BIGINT NOT NULL,
    review_direction   NVARCHAR(30) NOT NULL,
    rating             TINYINT NOT NULL,
    review_comment     NVARCHAR(2000) NULL,
    reviewed_at        DATETIME2(0) NOT NULL
        CONSTRAINT DF_Review_ReviewedAt DEFAULT (SYSDATETIME()),
    CONSTRAINT PK_Review PRIMARY KEY (review_id),
    CONSTRAINT UQ_Review_AssignmentReviewer UNIQUE (assignment_id, reviewer_user_id),
    CONSTRAINT FK_Review_Assignment FOREIGN KEY (assignment_id)
        REFERENCES dbo.Assignment(assignment_id),
    CONSTRAINT FK_Review_Reviewer FOREIGN KEY (reviewer_user_id)
        REFERENCES dbo.UserAccount(user_id),
    CONSTRAINT FK_Review_Reviewee FOREIGN KEY (reviewee_user_id)
        REFERENCES dbo.UserAccount(user_id),
    CONSTRAINT CK_Review_Direction
        CHECK (review_direction IN (N'CLIENT_TO_FREELANCER', N'FREELANCER_TO_CLIENT')),
    CONSTRAINT CK_Review_Rating CHECK (rating BETWEEN 1 AND 5),
    CONSTRAINT CK_Review_DifferentUsers CHECK (reviewer_user_id <> reviewee_user_id)
);
GO

--Manager Report analysis 

CREATE TABLE dbo.ManagerReport
(
    report_id BIGINT IDENTITY(1,1) NOT NULL,
    manager_id BIGINT NOT NULL,
    report_type NVARCHAR(30) NOT NULL,
    generated_at DATETIME2(0) NOT NULL
        DEFAULT SYSDATETIME(),
    period_start DATE NULL,
    period_end DATE NULL,

    CONSTRAINT PK_ManagerReport
        PRIMARY KEY (report_id),

    CONSTRAINT FK_ManagerReport_Manager
        FOREIGN KEY (manager_id)
        REFERENCES dbo.Manager(manager_id),

    CONSTRAINT CK_ManagerReport_Type
        CHECK (report_type IN
        (
            'PROJECTS',
            'FREELANCERS',
            'CLIENTS',
            'SERVICES',
            'PAYMENTS',
            'REVENUE'
        )),

    CONSTRAINT CK_ManagerReport_Period
        CHECK (
            period_start IS NULL
            OR period_end IS NULL
            OR period_start <= period_end
        )
);
GO

-- dispute (connects with 'UserAccount', Freelancer', Client', Project', Assignment', Payment', Review', Dispute)
CREATE TABLE dbo.Dispute
(
    dispute_id          BIGINT IDENTITY(1,1) NOT NULL,
    assignment_id       BIGINT NOT NULL,
    raised_by_user_id   BIGINT NOT NULL,
    admin_id            BIGINT NULL, -- NULL until an admin claims/is assigned the dispute
    dispute_reason      NVARCHAR(100) NOT NULL,
    description         NVARCHAR(2000) NOT NULL,
    dispute_status      NVARCHAR(30) NOT NULL
        CONSTRAINT DF_Dispute_Status DEFAULT (N'OPEN'),
    resolution_notes    NVARCHAR(2000) NULL,
    created_at          DATETIME2(0) NOT NULL
        CONSTRAINT DF_Dispute_CreatedAt DEFAULT (SYSDATETIME()),
    resolved_at         DATETIME2(0) NULL,

    CONSTRAINT PK_Dispute PRIMARY KEY (dispute_id),
    CONSTRAINT FK_Dispute_Assignment FOREIGN KEY (assignment_id)
        REFERENCES dbo.Assignment(assignment_id),
    CONSTRAINT FK_Dispute_RaisedBy FOREIGN KEY (raised_by_user_id)
        REFERENCES dbo.UserAccount(user_id),
    CONSTRAINT FK_Dispute_Admin FOREIGN KEY (admin_id)
        REFERENCES dbo.Admin(admin_id),
    CONSTRAINT CK_Dispute_Status
        CHECK (dispute_status IN (N'OPEN', N'UNDER_REVIEW', N'RESOLVED', N'REJECTED', N'ESCALATED')),
    CONSTRAINT CK_Dispute_ResolvedDate
        CHECK (dispute_status NOT IN (N'RESOLVED', N'REJECTED') OR resolved_at IS NOT NULL)
);
GO

--Audit log for admins 
CREATE TABLE dbo.AdminAuditLog
(
    audit_id        BIGINT IDENTITY(1,1) NOT NULL,
    admin_id        BIGINT NOT NULL,
    action_type     NVARCHAR(50) NOT NULL,
    target_table    NVARCHAR(50) NOT NULL,
    target_record_id BIGINT NOT NULL,
    action_details  NVARCHAR(1000) NULL,
    performed_at    DATETIME2(0) NOT NULL
        CONSTRAINT DF_AdminAuditLog_PerformedAt DEFAULT (SYSDATETIME()),

    CONSTRAINT PK_AdminAuditLog PRIMARY KEY (audit_id),
    CONSTRAINT FK_AdminAuditLog_Admin FOREIGN KEY (admin_id)
        REFERENCES dbo.Admin(admin_id),
    CONSTRAINT CK_AdminAuditLog_TargetTable
        CHECK (target_table IN (N'UserAccount', N'Freelancer', N'Client', N'Project', N'Assignment', N'Payment', N'Review', N'Dispute'))
);
GO

--indexes for joints and filters 
CREATE INDEX IX_Project_ClientStatus ON dbo.Project(client_id, project_status);
CREATE INDEX IX_ProjectRequirement_Skill ON dbo.ProjectRequirement(skill_id);
CREATE INDEX IX_Proposal_ProjectStatus ON dbo.Proposal(project_id, proposal_status);
CREATE INDEX IX_Proposal_FreelancerDate ON dbo.Proposal(freelancer_id, submitted_at);
CREATE INDEX IX_Payment_AssignmentStatus ON dbo.Payment(assignment_id, payment_status);
CREATE INDEX IX_Review_Assignment ON dbo.Review(assignment_id);
CREATE INDEX IX_ManagerReport_ManagerDate ON dbo.ManagerReport(manager_id, generated_at DESC);
Go
GO


-- ------------------------------------------------------------
-- Member 2 - triggers, functions, views, procedures
-- ------------------------------------------------------------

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


-- ------------------------------------------------------------
-- Member 3 - users, freelancers, clients, skills, services
-- ------------------------------------------------------------

USE AIFreelancerPlatform;
GO

-- ids are set by hand so the freelancer/client rows below always match
SET IDENTITY_INSERT dbo.AICategory ON;
INSERT INTO dbo.AICategory (category_id, category_name, category_type, description)
VALUES
    (1, N'Machine Learning',            N'Both', N'Models that learn from data to predict things'),
    (2, N'Natural Language Processing', N'Both', N'Working with text like chatbots and summaries'),
    (3, N'Computer Vision',             N'Both', N'Getting information out of images and video'),
    (4, N'Generative AI',               N'Both', N'Large language models and generated content'),
    (5, N'Data Analytics',              N'Both', N'Reports, dashboards and forecasts from company data');
SET IDENTITY_INSERT dbo.AICategory OFF;

SET IDENTITY_INSERT dbo.UserAccount ON;
INSERT INTO dbo.UserAccount (user_id, email, password_hash, f_name, l_name, phone_number, created_at)
VALUES
    (1, N'kasun.perera@aihub.lk',    N'hash_kasun_01',    N'Kasun',    N'Perera',      N'+94771234501', N'2026-09-01'),
    (2, N'naduni.silva@aihub.lk',    N'hash_naduni_02',   N'Naduni',   N'Silva',       N'+94771234502', N'2026-09-02'),
    (3, N'tharindu.jay@aihub.lk',    N'hash_tharindu_03', N'Tharindu', N'Jayasinghe',  N'+94771234503', N'2026-09-03'),
    (4, N'amaya.fernando@aihub.lk',  N'hash_amaya_04',    N'Amaya',    N'Fernando',    N'+94771234504', N'2026-09-04'),
    (5, N'dilshan.r@aihub.lk',       N'hash_dilshan_05',  N'Dilshan',  N'Ratnayake',   N'+94771234505', N'2026-09-05'),
    (6, N'ishara.m@aihub.lk',        N'hash_ishara_06',   N'Ishara',   N'Mendis',      N'+94771234506', N'2026-09-06'),
    (7, N'ravindu.sen@aihub.lk',     N'hash_ravindu_07',  N'Ravindu',  N'Senanayake',  N'+94771234507', N'2026-09-07'),
    (8, N'chathuri.w@aihub.lk',      N'hash_chathuri_08', N'Chathuri', N'Wickrama',    N'+94771234508', N'2026-09-08'),
    (9, N'malith.d@aihub.lk',        N'hash_malith_09',   N'Malith',   N'Dias',        N'+94771234509', N'2026-09-09'),
    (10, N'sachini.g@aihub.lk',       N'hash_sachini_10',  N'Sachini',  N'Gunasekara',  N'+94771234510', N'2026-09-10'),
    (11, N'ops@lankafintech.lk',      N'hash_client_11',   N'Roshan',   N'De Silva',    N'+94712345611', N'2026-09-11'),
    (12, N'tech@ceylonretail.lk',     N'hash_client_12',   N'Anjali',   N'Kumar',       N'+94712345612', N'2026-09-12'),
    (13, N'healthtech@medpulse.lk',   N'hash_client_13',   N'Dinesh',   N'Abeywick',    N'+94712345613', N'2026-09-13'),
    (14, N'logistics@cargoflow.lk',   N'hash_client_14',   N'Nimali',   N'Kariyawasam', N'+94712345614', N'2026-09-14'),
    (15, N'edusmart@campuscloud.lk',  N'hash_client_15',   N'Nuwan',    N'Gunawardena', N'+94712345615', N'2026-09-15'),
    (16, N'agritech@greenharvest.lk', N'hash_client_16',   N'Thilina',  N'Bandara',     N'+94712345616', N'2026-09-16'),
    (17, N'travel@islandstays.lk',    N'hash_client_17',   N'Sanduni',  N'Rajapaksha',  N'+94712345617', N'2026-09-17'),
    (18, N'media@pulsewave.lk',       N'hash_client_18',   N'Kavinda',  N'Peiris',      N'+94712345618', N'2026-09-18'),
    (19, N'energy@gridsmart.lk',      N'hash_client_19',   N'Hasini',   N'Wijesinghe',  N'+94712345619', N'2026-09-19'),
    (20, N'shop@urbanmart.lk',        N'hash_client_20',   N'Shehan',   N'Alwis',       N'+94712345620', N'2026-09-20'),
    -- 21 and 22 are staff, their Admin and Manager rows are in the member4 and member6 admin files
    (21, N'admin@aihub.lk',   N'hash_admin_21',   N'Pasindu', N'Herath',  N'+94701234521', N'2026-08-01'),
    (22, N'manager@aihub.lk', N'hash_manager_22', N'Minoli',  N'Jayawardena', N'+94701234522', N'2026-08-01');
SET IDENTITY_INSERT dbo.UserAccount OFF;

INSERT INTO dbo.Freelancer (
    freelancer_id, display_name, professional_title, biography,
    hourly_rate, portfolio_url, availability_status
)
VALUES
    (1,  N'Kasun AI Labs',     N'Machine Learning Engineer',       N'Builds prediction and fraud models in Python.',    13500.00, N'https://portfolio.example.com/kasun-ml',     N'Available'),
    (2,  N'Naduni NLP Studio', N'NLP & LLM Specialist',            N'Makes chatbots and search tools for company documents.',            15000.00, N'https://portfolio.example.com/naduni-nlp',   N'Available'),
    (3,  N'Tharindu Vision',   N'Computer Vision Engineer',        N'Works mostly on object detection and OCR.',   16500.00, N'https://portfolio.example.com/tharindu-cv',  N'Busy'),
    (4,  N'Amaya GenAI',       N'Generative AI Architect',         N'Builds AI assistants and fine tunes open models.',         18000.00, N'https://portfolio.example.com/amaya-genai',  N'Available'),
    (5,  N'Dilshan Analytics', N'Data Scientist & BI Analyst',     N'Forecasting and dashboards for small businesses.',   12000.00, N'https://portfolio.example.com/dilshan-da',   N'Available'),
    (6,  N'Ishara DeepTech',   N'Deep Learning Researcher',        N'Deep learning for time series data.',       15600.00, N'https://portfolio.example.com/ishara-dl',    N'Available'),
    (7,  N'Ravindu MLOps',     N'Applied ML & Deployment Dev',     N'Puts ML models into production and keeps them running.',  14400.00, N'https://portfolio.example.com/ravindu-ml',   N'Busy'),
    (8,  N'Chathuri TextAI',   N'NLP & Document Automation Dev',   N'Document automation and sentiment analysis.',     12600.00, N'https://portfolio.example.com/chathuri-nlp', N'Available'),
    (9,  N'Malith VisualAI',   N'Computer Vision & Edge AI Dev',   N'Camera based tools for shops and farms.',     14100.00, N'https://portfolio.example.com/malith-cv',    N'Available'),
    (10, N'Sachini Insights',  N'Predictive Analytics Consultant', N'Churn prediction and pricing models for retail.',     13200.00, N'https://portfolio.example.com/sachini-da',   N'Available');
INSERT INTO dbo.Client (client_id, client_type, organization_name, website_url)
VALUES
    (11, N'Organization', N'Lanka FinTech Solutions', N'https://lankafintech.lk'),
    (12, N'Organization', N'Ceylon Retail Group',     N'https://ceylonretail.lk'),
    (13, N'Organization', N'MedPulse Health Systems', N'https://medpulse.lk'),
    (14, N'Organization', N'CargoFlow Logistics',     N'https://cargoflow.lk'),
    (15, N'Organization', N'CampusCloud EdTech',      N'https://campuscloud.lk'),
    (16, N'Organization', N'GreenHarvest AgriTech',   N'https://greenharvest.lk'),
    (17, N'Individual',   NULL,                      NULL),
    (18, N'Organization', N'PulseWave Digital Media', N'https://pulsewave.lk'),
    (19, N'Organization', N'GridSmart Energy',        N'https://gridsmart.lk'),
    (20, N'Organization', N'UrbanMart Commerce',      N'https://urbanmart.lk');
SET IDENTITY_INSERT dbo.AISkill ON;
INSERT INTO dbo.AISkill (skill_id, category_id, skill_name, description)
VALUES
    (1, 1, N'Scikit-Learn & XGBoost',       N'Classic ML on table data'),
    (2, 1, N'Time-Series Forecasting',      N'Forecasting values over time'),
    (3, 2, N'Transformer NLP & BERT',       N'Text models like BERT for classifying text'),
    (4, 2, N'Information Retrieval & RAG',  N'Search over documents and answering questions from them'),
    (5, 3, N'YOLO Object Detection',        N'Finding objects in images and video'),
    (6, 3, N'Optical Character Recognition',  N'Reading text from scanned documents'),
    (7, 4, N'LLM Prompt & Agent Design',    N'Writing prompts and building LLM agents'),
    (8, 4, N'LoRA & Model Fine-Tuning',     N'Training an existing model on your own data'),
    (9, 5, N'Predictive Churn Modeling',    N'Finding customers likely to leave'),
    (10, 5, N'SQL & BI Data Modeling',       N'SQL queries and data for dashboards');
SET IDENTITY_INSERT dbo.AISkill OFF;

SET IDENTITY_INSERT dbo.AIService ON;
INSERT INTO dbo.AIService (service_id, category_id, service_name, description)
VALUES
    (1, 1, N'Custom ML Predictive Model',        N'A prediction model built and tested for your data'),
    (2, 1, N'Fraud & Risk Scoring Pipeline',     N'Scores transactions or sign ups by risk'),
    (3, 2, N'Customer Support AI Chatbot',       N'A chatbot that answers from your FAQ and help pages'),
    (4, 2, N'Automated Document Summarizer',     N'Short summaries of long documents'),
    (5, 3, N'Visual Quality Inspection',         N'Spots faulty products from photos or cameras'),
    (6, 3, N'Receipt & Invoice OCR Extractor',   N'Turns scanned receipts and forms into data'),
    (7, 4, N'Enterprise RAG Knowledge Bot',      N'Answers staff questions from company files'),
    (8, 4, N'AI Content & Workflow Assistant',   N'Uses AI to draft and sort content'),
    (9, 5, N'Sales & Demand Forecasting Pack',   N'Sales and stock forecasts with charts'),
    (10, 5, N'Customer Analytics & Segmentation', N'Groups customers and suggests who to contact');
SET IDENTITY_INSERT dbo.AIService OFF;
INSERT INTO dbo.FreelancerSkill (freelancer_id, skill_id, proficiency_level, years_experience)
VALUES
    (1,  1, N'Expert',       4),
    (1,  2, N'Advanced',     3),
    (2,  3, N'Expert',       4),
    (2,  4, N'Expert',       3),
    (3,  5, N'Expert',       5),
    (3,  6, N'Advanced',     3),
    (4,  7, N'Expert',       3),
    (4,  8, N'Advanced',     2),
    (5,  9, N'Expert',       4),
    (5, 10, N'Expert',       5),
    (6,  2, N'Advanced',     3),
    (7,  1, N'Advanced',     3),
    (8,  3, N'Intermediate', 2),
    (9,  5, N'Advanced',     3),
    (10, 9, N'Advanced',     4);
INSERT INTO dbo.FreelancerService (freelancer_id, service_id, base_rate)
VALUES
    (1,  1, 135000.00),
    (1,  2, 180000.00),
    (2,  3, 150000.00),
    (2,  4, 120000.00),
    (3,  5, 225000.00),
    (3,  6, 144000.00),
    (4,  7, 240000.00),
    (4,  8, 126000.00),
    (5,  9, 165000.00),
    (5, 10, 138000.00),
    (6,  1, 156000.00),
    (7,  2, 174000.00),
    (8,  4, 114000.00),
    (9,  5, 195000.00),
    (10, 9, 147000.00);
SELECT * FROM dbo.Freelancer;
SELECT * FROM dbo.Client;
SELECT * FROM dbo.AISkill;
SELECT * FROM dbo.AIService;
SELECT * FROM dbo.AICategory;
SELECT * FROM dbo.UserAccount;
SELECT * FROM dbo.FreelancerSkill;
SELECT * FROM dbo.FreelancerService;
GO


-- ------------------------------------------------------------
-- Member 4 - admins
-- ------------------------------------------------------------

USE AIFreelancerPlatform;
GO

-- Member 4 - admins
-- run after insert_sample_data.sql (admin user 21 is made there)

SET IDENTITY_INSERT dbo.UserAccount ON;
INSERT INTO dbo.UserAccount (user_id, email, password_hash, f_name, l_name, phone_number, created_at)
VALUES
    (23, N'nethmi.admin@aihub.lk',   N'hash_admin_23', N'Nethmi',   N'Wijeratne',   N'+94701234523', N'2026-08-01'),
    (24, N'yohan.admin@aihub.lk',    N'hash_admin_24', N'Yohan',    N'Fonseka',     N'+94701234524', N'2026-08-03'),
    (25, N'shalini.admin@aihub.lk',  N'hash_admin_25', N'Shalini',  N'Ekanayake',   N'+94701234525', N'2026-08-05'),
    (26, N'dineth.admin@aihub.lk',   N'hash_admin_26', N'Dineth',   N'Samaraweera', N'+94701234526', N'2026-08-10'),
    (27, N'piumi.admin@aihub.lk',    N'hash_admin_27', N'Piumi',    N'Rathnayake',  N'+94701234527', N'2026-08-12'),
    (28, N'chamath.admin@aihub.lk',  N'hash_admin_28', N'Chamath',  N'Liyanage',    N'+94701234528', N'2026-08-15'),
    (29, N'oshadi.admin@aihub.lk',   N'hash_admin_29', N'Oshadi',   N'Jayasekara',  N'+94701234529', N'2026-08-20'),
    (30, N'lahiru.admin@aihub.lk',   N'hash_admin_30', N'Lahiru',   N'Wickramaratne', N'+94701234530', N'2026-09-01'),
    (31, N'tharushi.admin@aihub.lk', N'hash_admin_31', N'Tharushi', N'Gamage',      N'+94701234531', N'2026-09-05');
SET IDENTITY_INSERT dbo.UserAccount OFF;

INSERT INTO dbo.Admin (admin_id, staff_reference)
VALUES
    (21, N'ADM-001'),
    (23, N'ADM-002'),
    (24, N'ADM-003'),
    (25, N'ADM-004'),
    (26, N'ADM-005'),
    (27, N'ADM-006'),
    (28, N'ADM-007'),
    (29, N'ADM-008'),
    (30, N'ADM-009'),
    (31, N'ADM-010');

SELECT * FROM dbo.Admin;
GO


-- ------------------------------------------------------------
-- Member 4 - projects and requirements
-- ------------------------------------------------------------

USE AIFreelancerPlatform;
GO

-- projects and their required skills
-- needs insert_sample_data.sql first (clients 11-20, skills 1-10)
-- swap for Apsara's data later but keep the same ids

SET IDENTITY_INSERT dbo.Project ON;
INSERT INTO dbo.Project (project_id, client_id, project_title, project_description, posted_at, project_status, budget_min, budget_max, deadline)
VALUES
    (1,  11, N'Fraud detection for card payments',     N'Score card transactions in real time and flag the risky ones for the fraud team to check.',          '2026-10-28', N'IN_PROGRESS', 450000.00, 750000.00, '2026-12-20'),
    (2,  12, N'Weekly demand forecasting',             N'Forecast weekly sales for 40 stores so we can plan stock better before the holiday season.',         '2026-08-10', N'COMPLETED',   300000.00, 450000.00, '2026-09-15'),
    (3,  13, N'Medical report summariser',             N'Summarise long discharge reports into a short note doctors can read in under a minute.',             '2026-11-02', N'IN_PROGRESS', 360000.00, 540000.00, '2026-12-20'),
    (4,  14, N'Invoice and delivery note OCR',         N'Read scanned invoices and delivery notes and put the key fields into our system.',                   '2026-08-22', N'COMPLETED',    240000.00, 360000.00, '2026-09-25'),
    (5,  15, N'Student support chatbot',               N'A chatbot that answers student questions using our course handbook and FAQ pages.',                  '2026-11-18', N'IN_PROGRESS', 420000.00, 600000.00, '2027-01-15'),
    (6,  16, N'Crop disease detection from leaf photos', N'Farmers upload a leaf photo and get the likely disease and what to do next.',                       '2026-08-25', N'COMPLETED',   360000.00, 540000.00, '2026-10-05'),
    (7,  17, N'Hotel review sentiment dashboard',      N'Pull our guest reviews and show what people like and complain about each month.',                    '2026-09-20', N'COMPLETED',    150000.00,  270000.00, '2026-10-20'),
    (8,  18, N'Fine-tune an LLM for ad copy',          N'Fine-tune an open model on our past campaigns so it writes ad copy in our style.',                   '2026-10-10', N'ON_HOLD',     540000.00, 750000.00, '2026-12-05'),
    (9,  19, N'Household energy usage forecasting',    N'Predict next month''s electricity use for each customer area from meter data.',                      '2026-11-12', N'IN_PROGRESS', 300000.00, 450000.00, '2026-12-25'),
    (10, 20, N'Customer churn prediction',             N'Find which loyalty card members are likely to stop shopping with us so we can reach out first.',    '2026-08-15', N'COMPLETED',    270000.00, 420000.00, '2026-09-20'),
    (11, 11, N'KYC document checker',                  N'Read NIC and passport scans during sign up and flag anything that does not match the form.',        '2026-11-28', N'OPEN',         240000.00, 360000.00, '2027-01-20'),
    (12, 13, N'X-ray triage classifier',               N'Sort incoming chest X-rays so the urgent ones reach a radiologist first.',                           '2026-11-25', N'OPEN',        450000.00, 660000.00, '2027-02-15'),
    (13, 12, N'Shelf monitoring with store cameras',   N'Use the store cameras to spot empty shelves and send an alert to staff.',                            '2026-11-20', N'OPEN',        360000.00, 540000.00, '2027-01-31'),
    (14, 15, N'Exam timetable optimiser',              N'Build exam timetables with no clashes and as few back to back exams as possible.',                   '2026-12-01', N'OPEN',         180000.00, 300000.00, '2027-01-25');
SET IDENTITY_INSERT dbo.Project OFF;

INSERT INTO dbo.ProjectRequirement (project_id, skill_id, requirement_level, minimum_proficiency)
VALUES
    (1,  1,  N'MUST_HAVE', N'ADVANCED'),
    (1,  9,  N'PREFERRED', N'INTERMEDIATE'),
    (2,  2,  N'MUST_HAVE', N'ADVANCED'),
    (3,  3,  N'MUST_HAVE', N'ADVANCED'),
    (3,  4,  N'PREFERRED', N'INTERMEDIATE'),
    (4,  6,  N'MUST_HAVE', N'INTERMEDIATE'),
    (5,  4,  N'MUST_HAVE', N'ADVANCED'),
    (5,  7,  N'MUST_HAVE', N'INTERMEDIATE'),
    (6,  5,  N'MUST_HAVE', N'ADVANCED'),
    (7,  3,  N'MUST_HAVE', N'INTERMEDIATE'),
    (8,  8,  N'MUST_HAVE', N'EXPERT'),
    (9,  2,  N'MUST_HAVE', N'ADVANCED'),
    (9,  10, N'PREFERRED', N'INTERMEDIATE'),
    (10, 9,  N'MUST_HAVE', N'ADVANCED'),
    (11, 6,  N'MUST_HAVE', N'ADVANCED'),
    (12, 5,  N'MUST_HAVE', N'EXPERT'),
    (13, 5,  N'MUST_HAVE', N'ADVANCED'),
    (13, 10, N'PREFERRED', N'INTERMEDIATE'),
    (14, 10, N'MUST_HAVE', N'INTERMEDIATE');

SELECT * FROM dbo.Project;
SELECT * FROM dbo.ProjectRequirement;
GO


-- ------------------------------------------------------------
-- Member 5 - proposals and assignments
-- ------------------------------------------------------------

USE AIFreelancerPlatform;
GO

-- Member 5 - proposals and assignments
-- run after member4_project_sample_data.sql (projects 1-14) and after member2-advanced-sql.sql
-- one ACCEPTED proposal per assigned project

SET IDENTITY_INSERT dbo.Proposal ON;
INSERT INTO dbo.Proposal (proposal_id, project_id, freelancer_id, submitted_at, cover_letter, proposed_amount, estimated_days, proposal_status)
VALUES
    (1,  1,  1,  '2026-10-30', N'I have built fraud models with XGBoost for two banks. I can have a first version scoring transactions within two weeks.', 540000.00, 30, N'ACCEPTED'),
    (2,  1,  7,  '2026-10-31', N'I can build the model and also set up the service that scores each transaction as it comes in.',                              630000.00, 35, N'REJECTED'),
    (3,  2,  6,  '2026-08-12', N'Forecasting store sales is most of what I do. I will use your last three years of sales and the holiday calendar.',            360000.00, 21, N'ACCEPTED'),
    (4,  2,  5,  '2026-08-13', N'I can do the forecasts and a simple dashboard so the store managers can see them every week.',                               405000.00, 25, N'REJECTED'),
    (5,  3,  2,  '2026-11-04', N'I have worked on clinical text before and know how careful summaries need to be. Doctors can review the first batch.',       450000.00, 28, N'ACCEPTED'),
    (6,  3,  8,  '2026-11-05', N'I automate document work and can get the summaries into the format your doctors already use.',                               330000.00, 30, N'REJECTED'),
    (7,  4,  3,  '2026-08-24', N'OCR on invoices is a good fit for me. I will train it on your own scans so it handles the bad quality ones.',                 285000.00,  18, N'ACCEPTED'),
    (8,  5,  4,  '2026-11-20', N'I will build the chatbot on top of your handbook so it only answers from your own material and links the source.',           480000.00, 30, N'ACCEPTED'),
    (9,  5,  2,  '2026-11-21', N'I have made a few support chatbots for universities and can start next week.',                                              525000.00, 25, N'REJECTED'),
    (10, 6,  9,  '2026-08-27', N'I build camera based models that run on phones, so farmers can use it even with a weak signal.',                             420000.00, 24, N'ACCEPTED'),
    (11, 7,  8,  '2026-09-22', N'Sentiment on reviews is quick for me. You will get a monthly dashboard with the main topics people mention.',                210000.00,  14, N'ACCEPTED'),
    (12, 8,  4,  '2026-10-12', N'I have fine-tuned open models with LoRA for marketing teams. I need around 2000 of your past ads to start.',                 600000.00, 40, N'ACCEPTED'),
    (13, 9,  5,  '2026-11-14', N'I will use meter data and weather to forecast each area. You will also get a report on what drives the usage.',              390000.00, 26, N'ACCEPTED'),
    (14, 9,  6,  '2026-11-15', N'Time series is my main area. I can do the forecasts plus alerts when usage looks unusual.',                                   375000.00, 30, N'REJECTED'),
    (15, 10, 10, '2026-08-17', N'Churn models for retail are what I do most. I will also tell you which customers are worth contacting first.',              330000.00, 20, N'ACCEPTED'),
    (16, 10, 1,  '2026-08-18', N'I can build the churn model and hand over the code so your team can retrain it later.',                                     375000.00, 18, N'REJECTED'),
    (17, 11, 3,  '2026-11-30', N'I built an OCR pipeline for a bank last year that reads NICs and passports and checks them against form data.',             270000.00,  20, N'SUBMITTED'),
    (18, 11, 9,  '2026-11-29', N'Edge OCR on phones is my thing. I can also add a check for blurry photos before they are uploaded.',                        294000.00,  22, N'UNDER_REVIEW'),
    (19, 12, 3,  '2026-11-27', N'I have trained detection models on medical images before and can work with your radiologists on labelling.',              510000.00, 35, N'SUBMITTED'),
    (20, 13, 9,  '2026-11-22', N'I built a shelf monitoring tool for a supermarket chain. It already runs on normal store cameras.',                          450000.00, 30, N'SUBMITTED'),
    (21, 13, 7,  '2026-11-23', N'I can set this up and keep it running on your servers.',                                                                    480000.00, 28, N'WITHDRAWN');
SET IDENTITY_INSERT dbo.Proposal OFF;

-- the trigger runs here too
SET IDENTITY_INSERT dbo.Assignment ON;
INSERT INTO dbo.Assignment (assignment_id, proposal_id, assigned_at, start_date, expected_end_date, completed_at, agreed_amount, assignment_status)
VALUES
    (1,  1,  '2026-11-08', '2026-11-10', '2026-12-10', NULL,         540000.00, N'IN_PROGRESS'),
    (2,  3,  '2026-08-18', '2026-08-20', '2026-09-10', '2026-09-08', 360000.00, N'COMPLETED'),
    (3,  5,  '2026-11-12', '2026-11-15', '2026-12-13', NULL,         450000.00, N'IN_PROGRESS'),
    (4,  7,  '2026-08-30', '2026-09-01', '2026-09-19', '2026-09-18',  285000.00, N'COMPLETED'),
    (5,  8,  '2026-12-05', '2026-12-10', '2027-01-09', NULL,         480000.00, N'NOT_STARTED'),
    (6,  10, '2026-09-02', '2026-09-05', '2026-09-29', '2026-09-27', 420000.00, N'COMPLETED'),
    (7,  11, '2026-09-29', '2026-10-01', '2026-10-15', '2026-10-14',  210000.00, N'COMPLETED'),
    (8,  12, '2026-10-18', '2026-10-20', '2026-11-29', NULL,         600000.00, N'ON_HOLD'),
    (9,  13, '2026-11-18', '2026-11-20', '2026-12-16', NULL,         390000.00, N'IN_PROGRESS'),
    (10, 15, '2026-08-23', '2026-08-25', '2026-09-14', '2026-09-12', 330000.00, N'COMPLETED');
SET IDENTITY_INSERT dbo.Assignment OFF;

-- trigger changed project 8 to IN_PROGRESS, set it back to ON_HOLD
UPDATE dbo.Project SET project_status = N'ON_HOLD' WHERE project_id = 8;

SELECT * FROM dbo.Proposal;
SELECT * FROM dbo.Assignment;
GO


-- ------------------------------------------------------------
-- Member 6 - payments and reviews
-- ------------------------------------------------------------

USE AIFreelancerPlatform;
GO

-- Member 6 - payments and reviews
-- run after member5_sample_data.sql (assignments 1-10) and after member2_advanced_sql.sql
-- finished assignments (2, 4, 6, 7, 10) are paid in full, the others are part paid
-- PENDING + PAID never goes over the agreed amount, so the payment trigger lets all of these in

SET IDENTITY_INSERT dbo.Payment ON;
INSERT INTO dbo.Payment (payment_id, assignment_id, amount, payment_date, payment_method, payment_status, transaction_reference, created_at)
VALUES
    (1,  2,  180000.00, '2026-08-28', N'BANK_TRANSFER', N'PAID',     N'TXN-20260828-1', '2026-08-27'),
    (2,  2,  180000.00, '2026-09-09', N'BANK_TRANSFER', N'PAID',     N'TXN-20260909-2', '2026-09-08'),
    (3,  4,  285000.00, '2026-09-19', N'CARD',          N'PAID',     N'TXN-20260919-3', '2026-09-19'),
    (4,  6,  210000.00, '2026-09-15', N'WALLET',        N'PAID',     N'TXN-20260915-4', '2026-09-15'),
    (5,  6,  210000.00, '2026-09-28', N'WALLET',        N'PAID',     N'TXN-20260928-5', '2026-09-28'),
    (6,  7,  210000.00, '2026-10-15', N'CARD',          N'PAID',     N'TXN-20261015-6', '2026-10-15'),
    (7,  10, 330000.00, '2026-09-13', N'BANK_TRANSFER', N'PAID',    N'TXN-20260913-7', '2026-09-12'),
    (8,  1,  270000.00, '2026-11-25', N'CARD',          N'PAID',     N'TXN-20261125-8', '2026-11-25'),
    (9,  3,  225000.00, '2026-11-30', N'BANK_TRANSFER', N'PAID',     N'TXN-20261130-9', '2026-11-29'),
    (10, 8,  150000.00, '2026-10-30', N'CARD',          N'PAID',     N'TXN-20261030-10', '2026-10-30'),
    (11, 9,  195000.00, NULL,         N'BANK_TRANSFER', N'PENDING',  NULL,              '2026-12-04'),
    (12, 1,  120000.00, '2026-12-01', N'CARD',          N'FAILED',   NULL,              '2026-12-01'),
    (13, 3,  90000.00, '2026-11-20', N'WALLET',        N'REFUNDED', N'TXN-20261118-13', '2026-11-18');
SET IDENTITY_INSERT dbo.Payment OFF;

-- reviews both ways for the 5 finished assignments
-- client ids: 2 -> 12, 4 -> 14, 6 -> 16, 7 -> 17, 10 -> 20
-- freelancer ids: 2 -> 6, 4 -> 3, 6 -> 9, 7 -> 8, 10 -> 10
INSERT INTO dbo.Review (assignment_id, reviewer_user_id, reviewee_user_id, review_direction, rating, review_comment, reviewed_at)
VALUES
    (2,  12, 6,  N'CLIENT_TO_FREELANCER', 5, N'Forecasts were spot on for the holiday weeks. Stock planning was much easier.',  '2026-09-10'),
    (2,  6,  12, N'FREELANCER_TO_CLIENT', 5, N'Clean sales data and quick answers to every question.',                         '2026-09-10'),
    (4,  14, 3,  N'CLIENT_TO_FREELANCER', 4, N'Reads most invoices well. A few handwritten notes still need checking by hand.', '2026-09-20'),
    (4,  3,  14, N'FREELANCER_TO_CLIENT', 5, N'Paid on time and gave plenty of sample scans to train on.',                     '2026-09-20'),
    (6,  16, 9,  N'CLIENT_TO_FREELANCER', 5, N'Farmers are already using it. Works fine on cheap phones too.',                 '2026-09-29'),
    (6,  9,  16, N'FREELANCER_TO_CLIENT', 4, N'Good project. Getting labelled photos took a bit longer than planned.',          '2026-09-29'),
    (7,  17, 8,  N'CLIENT_TO_FREELANCER', 4, N'Nice monthly dashboard, easy to read. Would hire again.',                       '2026-10-16'),
    (7,  8,  17, N'FREELANCER_TO_CLIENT', 5, N'Very clear about what she wanted from the start.',                              '2026-10-16'),
    (10, 20, 10, N'CLIENT_TO_FREELANCER', 5, N'The churn list was right. We kept a lot of customers we would have lost.',      '2026-09-14'),
    (10, 10, 20, N'FREELANCER_TO_CLIENT', 4, N'Friendly team, the loyalty card data needed some cleaning first.',              '2026-09-14');

SELECT * FROM dbo.Payment;
SELECT * FROM dbo.Review;
GO


-- ------------------------------------------------------------
-- Member 6 - managers, reports, disputes, audit log
-- ------------------------------------------------------------

USE AIFreelancerPlatform;
GO

-- Member 6 - managers, manager reports, disputes and the admin audit log
-- run after member6_sample_data.sql and member4_admin_sample_data.sql
-- (needs assignments 1-10, admins 21 and 23-31, manager user 22)

SET IDENTITY_INSERT dbo.UserAccount ON;
INSERT INTO dbo.UserAccount (user_id, email, password_hash, f_name, l_name, phone_number, created_at)
VALUES
    (32, N'ruvini.manager@aihub.lk',  N'hash_manager_32', N'Ruvini',  N'Karunaratne', N'+94701234532', N'2026-07-20'),
    (33, N'sahan.manager@aihub.lk',   N'hash_manager_33', N'Sahan',   N'Dissanayake', N'+94701234533', N'2026-07-22'),
    (34, N'ishani.manager@aihub.lk',  N'hash_manager_34', N'Ishani',  N'Weerasinghe', N'+94701234534', N'2026-07-25'),
    (35, N'kalana.manager@aihub.lk',  N'hash_manager_35', N'Kalana',  N'Amarasinghe', N'+94701234535', N'2026-07-28'),
    (36, N'methmi.manager@aihub.lk',  N'hash_manager_36', N'Methmi',  N'Senaratne',   N'+94701234536', N'2026-08-02'),
    (37, N'avishka.manager@aihub.lk', N'hash_manager_37', N'Avishka', N'Gunathilake', N'+94701234537', N'2026-08-04'),
    (38, N'senuri.manager@aihub.lk',  N'hash_manager_38', N'Senuri',  N'Abeysekera',  N'+94701234538', N'2026-08-06'),
    (39, N'janith.manager@aihub.lk',  N'hash_manager_39', N'Janith',  N'Kodikara',    N'+94701234539', N'2026-08-08'),
    (40, N'hiruni.manager@aihub.lk',  N'hash_manager_40', N'Hiruni',  N'Munasinghe',  N'+94701234540', N'2026-08-11');
SET IDENTITY_INSERT dbo.UserAccount OFF;

INSERT INTO dbo.Manager (manager_id, department, employment_date)
VALUES
    (22, N'Operations',         '2025-06-01'),
    (32, N'Finance',            '2024-03-15'),
    (33, N'Client Relations',   '2025-01-10'),
    (34, N'Freelancer Support', '2024-11-01'),
    (35, N'Quality',            '2025-04-20'),
    (36, N'Marketing',          '2025-08-05'),
    (37, N'Finance',            '2023-09-12'),
    (38, N'Operations',         '2025-10-01'),
    (39, N'Data and Reporting', '2024-06-17'),
    (40, N'Client Relations',   '2026-01-08');

INSERT INTO dbo.ManagerReport (manager_id, report_type, generated_at, period_start, period_end)
VALUES
    (22, 'PROJECTS',    '2026-09-01 09:15', '2026-08-01', '2026-08-31'),
    (32, 'REVENUE',     '2026-09-02 10:30', '2026-08-01', '2026-08-31'),
    (32, 'PAYMENTS',    '2026-10-01 11:00', '2026-09-01', '2026-09-30'),
    (39, 'FREELANCERS', '2026-10-03 14:20', '2026-07-01', '2026-09-30'),
    (33, 'CLIENTS',     '2026-10-05 16:45', '2026-07-01', '2026-09-30'),
    (35, 'SERVICES',    '2026-10-10 09:05', '2026-08-01', '2026-09-30'),
    (37, 'REVENUE',     '2026-11-01 08:50', '2026-10-01', '2026-10-31'),
    (22, 'PROJECTS',    '2026-11-02 12:10', '2026-10-01', '2026-10-31'),
    (39, 'PAYMENTS',    '2026-12-01 10:00', '2026-11-01', '2026-11-30'),
    (34, 'FREELANCERS', '2026-12-03 15:30', '2026-09-01', '2026-11-30');

-- who raised it has to be the client or the freelancer on that assignment
-- assignment -> client, freelancer: 1 -> 11, 1 | 3 -> 13, 2 | 4 -> 14, 3 | 5 -> 15, 4 | 6 -> 16, 9
--                                   7 -> 17, 8 | 8 -> 18, 4 | 9 -> 19, 5 | 10 -> 20, 10
SET IDENTITY_INSERT dbo.Dispute ON;
INSERT INTO dbo.Dispute (dispute_id, assignment_id, raised_by_user_id, admin_id, dispute_reason, description, dispute_status, resolution_notes, created_at, resolved_at)
VALUES
    (1,  8,  4,  21,   N'Payment delay',        N'Only the first part of the payment came through and the project was put on hold.',        N'UNDER_REVIEW', NULL, '2026-11-20', NULL),
    (2,  8,  18, 23,   N'Scope change',         N'Freelancer asked for more money after we added two more ad formats.',                     N'ESCALATED',    NULL, '2026-11-22', NULL),
    (3,  1,  11, 24,   N'Missed milestone',     N'First version of the model was a week late.',                                              N'RESOLVED',     N'Freelancer shared a new plan with dates, client agreed to carry on.', '2026-11-28', '2026-12-02'),
    (4,  3,  2,  NULL, N'Late feedback',        N'Waiting more than a week for the doctors to check the sample summaries.',                  N'OPEN',         NULL, '2026-12-05', NULL),
    (5,  4,  14, 21,   N'Quality issue',        N'Handwritten notes on invoices are not being read properly.',                              N'RESOLVED',     N'Freelancer fixed it and added a manual check list for handwritten ones.', '2026-09-20', '2026-09-22'),
    (6,  9,  5,  25,   N'Payment delay',        N'Payment has been pending for a few days.',                                                 N'UNDER_REVIEW', NULL, '2026-12-06', NULL),
    (7,  7,  17, 26,   N'Late delivery',        N'Dashboard was delivered later than I expected.',                                           N'REJECTED',     N'Work was delivered before the agreed end date.', '2026-10-16', '2026-10-18'),
    (8,  5,  15, NULL, N'Start date',           N'Freelancer has not started yet even though the assignment is confirmed.',                  N'OPEN',         NULL, '2026-12-07', NULL),
    (9,  6,  9,  23,   N'Extra work not paid',  N'Client asked for a Sinhala version of the app screens which was not in the proposal.',     N'RESOLVED',     N'Client paid the extra as part of the second payment.', '2026-09-24', '2026-10-02'),
    (10, 10, 20, 27,   N'Data handling',        N'Not sure customer data was deleted after the project.',                                    N'REJECTED',     N'Freelancer showed the data was deleted, nothing else needed.', '2026-09-15', '2026-09-20');
SET IDENTITY_INSERT dbo.Dispute OFF;

INSERT INTO dbo.AdminAuditLog (admin_id, action_type, target_table, target_record_id, action_details, performed_at)
VALUES
    (21, N'RESOLVE_DISPUTE', N'Dispute',     5,  N'Closed after the OCR fix was accepted',             '2026-09-22 11:20'),
    (23, N'RESOLVE_DISPUTE', N'Dispute',     9,  N'Extra work paid with the second payment',           '2026-10-02 15:05'),
    (26, N'REJECT_DISPUTE',  N'Dispute',     7,  N'Delivered before the end date',                     '2026-10-18 09:40'),
    (27, N'REJECT_DISPUTE',  N'Dispute',     10, N'Proof of data deletion checked',                    '2026-09-20 13:15'),
    (24, N'RESOLVE_DISPUTE', N'Dispute',     3,  N'New dates agreed by both sides',                    '2026-12-02 10:30'),
    (21, N'REFUND_PAYMENT',  N'Payment',     13, N'Refunded Rs. 90,000 for the cancelled summary batch', '2026-11-20 16:00'),
    (25, N'CHECK_PAYMENT',   N'Payment',     11, N'Pending bank transfer, asked client for the slip',   '2026-12-06 12:45'),
    (28, N'VERIFY_ACCOUNT',  N'Freelancer',  3,  N'Checked portfolio and NIC',                         '2026-08-05 10:10'),
    (29, N'VERIFY_ACCOUNT',  N'Client',      17, N'Individual client, phone number confirmed',         '2026-08-18 14:35'),
    (30, N'UPDATE_STATUS',   N'Project',     8,  N'Set back to on hold while dispute 2 is looked at',  '2026-11-23 09:00'),
    (31, N'CHECK_REVIEW',    N'Review',      6,  N'Review was reported, read it and left it up',       '2026-10-01 17:25'),
    (24, N'RESET_PASSWORD',  N'UserAccount', 15, N'Client asked for a password reset',                 '2026-11-11 08:55');

SELECT * FROM dbo.Manager;
SELECT * FROM dbo.ManagerReport;
SELECT * FROM dbo.Dispute;
SELECT * FROM dbo.AdminAuditLog;
GO

