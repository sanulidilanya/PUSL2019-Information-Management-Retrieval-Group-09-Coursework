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
