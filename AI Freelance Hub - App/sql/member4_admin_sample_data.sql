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
