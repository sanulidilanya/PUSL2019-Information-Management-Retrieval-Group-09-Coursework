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
