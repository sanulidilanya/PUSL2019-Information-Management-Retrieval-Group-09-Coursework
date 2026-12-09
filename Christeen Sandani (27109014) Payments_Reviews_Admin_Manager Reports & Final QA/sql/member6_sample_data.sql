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
