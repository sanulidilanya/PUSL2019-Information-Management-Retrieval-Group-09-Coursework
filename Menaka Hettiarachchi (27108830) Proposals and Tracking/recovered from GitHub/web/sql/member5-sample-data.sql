-- =============================================
-- Correct Sample Data for Proposal Table (10 Records)
-- Member 5
-- =============================================

INSERT INTO dbo.Proposal 
(project_id, freelancer_id, cover_letter, proposed_amount, estimated_days, proposal_status)
VALUES
(1, 1, 'I have 4 years of experience building AI chatbots using Python, Rasa and Hugging Face.', 850.00, 21, N'SUBMITTED'),
(1, 2, 'Specialized in NLP and transformer models. Previously built similar chatbot systems.', 720.00, 18, N'SUBMITTED'),
(1, 3, 'I can handle both the AI model and the full backend integration.', 950.00, 25, N'UNDER_REVIEW'),
(2, 1, 'Strong background in Computer Vision with YOLO and OpenCV.', 1200.00, 30, N'SUBMITTED'),
(2, 4, 'Experienced in deep learning based object detection.', 1100.00, 28, N'ACCEPTED'),
(3, 2, 'Expert in Sentiment Analysis using BERT and RoBERTa models.', 680.00, 15, N'SUBMITTED'),
(3, 5, 'I have worked on multiple NLP projects including sentiment analysis.', 750.00, 16, N'REJECTED'),
(4, 3, 'Experienced in Generative AI using GPT and Stable Diffusion.', 1500.00, 35, N'SUBMITTED'),
(4, 1, 'Full-stack AI developer with experience in generative models.', 1350.00, 32, N'UNDER_REVIEW'),
(5, 4, 'Specialized in image classification using CNNs and Transfer Learning.', 950.00, 20, N'ACCEPTED');

-- =============================================
-- Correct Sample Data for Assignment Table (10 Records)
-- Member 5
-- =============================================

INSERT INTO dbo.Assignment 
(proposal_id, start_date, expected_end_date, completed_at, agreed_amount, assignment_status)
VALUES
(5, '2026-11-20', '2026-12-18', NULL, 1100.00, N'IN_PROGRESS'),
(10, '2026-11-25', '2026-12-15', NULL, 950.00, N'NOT_STARTED'),
(3, '2026-10-10', '2026-11-05', '2026-11-03', 950.00, N'COMPLETED'),
(6, '2026-10-05', '2026-10-20', '2026-10-18', 680.00, N'COMPLETED'),
(1, '2026-11-15', '2026-12-06', NULL, 850.00, N'IN_PROGRESS'),
(8, '2026-11-01', '2026-12-06', NULL, 1500.00, N'ON_HOLD'),
(4, '2026-09-12', '2026-10-12', '2026-10-10', 1200.00, N'COMPLETED'),
(9, '2026-11-28', '2026-12-30', NULL, 1350.00, N'NOT_STARTED'),
(2, '2026-10-01', '2026-10-19', '2026-10-17', 720.00, N'COMPLETED'),
(7, '2026-09-20', '2026-10-06', NULL, 750.00, N'CANCELLED');