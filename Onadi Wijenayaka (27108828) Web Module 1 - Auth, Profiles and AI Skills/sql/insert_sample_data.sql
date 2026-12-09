USE AIFreelancerPlatform;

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
    -- 21 = admin, 22 = manager
    (21, N'admin@aihub.lk',   N'hash_admin_21',   N'Pasindu', N'Herath',  N'+94701234521', N'2026-08-01'),
    (22, N'manager@aihub.lk', N'hash_manager_22', N'Minoli',  N'Jayawardena', N'+94701234522', N'2026-08-01');
SET IDENTITY_INSERT dbo.UserAccount OFF;

INSERT INTO dbo.Admin (admin_id, staff_reference) VALUES (21, N'ADM-001');
INSERT INTO dbo.Manager (manager_id, department, employment_date) VALUES (22, N'Operations', '2025-06-01');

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
SELECT * FROM dbo.Admin;
SELECT * FROM dbo.Manager;
SELECT * FROM dbo.Freelancer;
SELECT * FROM dbo.Client;
SELECT * FROM dbo.AISkill;
SELECT * FROM dbo.AIService;
SELECT * FROM dbo.AICategory;
SELECT * FROM dbo.UserAccount;
SELECT * FROM dbo.FreelancerSkill;
SELECT * FROM dbo.FreelancerService;