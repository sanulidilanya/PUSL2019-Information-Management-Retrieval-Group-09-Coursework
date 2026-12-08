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
