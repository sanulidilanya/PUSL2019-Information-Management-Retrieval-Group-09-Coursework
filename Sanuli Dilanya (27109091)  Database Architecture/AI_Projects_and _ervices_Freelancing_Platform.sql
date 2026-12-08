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












