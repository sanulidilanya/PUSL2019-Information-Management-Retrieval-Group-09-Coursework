const express = require('express');
const { query, getPool, sql } = require('../config/db');
const { requireRole } = require('../middleware/auth');

const router = express.Router();
router.use(requireRole('admin', 'manager'));

const isDate = (v) => /^\d{4}-\d{2}-\d{2}$/.test(v || '');

router.get('/', async (req, res, next) => {
  try {
    const user = req.session.user;
    const year = new Date().getFullYear();
    const from = isDate(req.query.from) ? req.query.from : year + '-01-01';
    const to = isDate(req.query.to) ? req.query.to : year + '-12-31';

    const kpi = (await query(
      `SELECT
         (SELECT ISNULL(SUM(dbo.fn_CalculateServiceFee(amount)), 0) FROM dbo.Payment WHERE payment_status = 'PAID') AS revenue,
         (SELECT ISNULL(SUM(amount), 0) FROM dbo.Payment WHERE payment_status = 'PAID') AS volume,
         (SELECT COUNT(*) FROM dbo.Payment WHERE payment_status = 'PENDING') AS pending,
         (SELECT COUNT(*) FROM dbo.Project) AS projects,
         (SELECT COUNT(*) FROM dbo.Project WHERE project_status = 'OPEN') AS open_projects,
         (SELECT COUNT(*) FROM dbo.Freelancer) AS freelancers,
         (SELECT COUNT(*) FROM dbo.Client) AS clients,
         (SELECT AVG(CAST(rating AS DECIMAL(4,2))) FROM dbo.Review) AS avg_rating,
         (SELECT COUNT(*) FROM dbo.Dispute WHERE dispute_status IN ('OPEN', 'UNDER_REVIEW', 'ESCALATED')) AS open_disputes`))[0];

    // Sonal's stored procedure gives monthly rows and a total row
    const report = await (await getPool()).request()
      .input('start_date', sql.Date, from)
      .input('end_date', sql.Date, to)
      .execute('dbo.sp_RevenueReport');
    const monthly = report.recordsets[0] || [];
    const period = (report.recordsets[1] || [])[0] || { payment_count: 0, total_payments: 0, platform_revenue: 0 };

    // keep a record when a manager runs the report for a date range (Sanuli's ManagerReport table)
    if (user.role === 'manager' && req.query.from && req.query.to) {
      await query(
        `INSERT INTO dbo.ManagerReport (manager_id, report_type, period_start, period_end)
         VALUES (@me, 'REVENUE', @from, @to)`, { me: user.id, from, to });
    }

    const top = await query(
      `SELECT TOP 5 freelancer_id, display_name, professional_title, completed_assignments, total_earned, average_rating
       FROM dbo.vw_FreelancerProjectSummary
       ORDER BY CASE WHEN average_rating IS NULL THEN 1 ELSE 0 END, average_rating DESC, total_earned DESC`);

    const byStatus = await query(
      `SELECT project_status, COUNT(*) AS total FROM dbo.Project GROUP BY project_status ORDER BY total DESC`);

    const byCategory = await query(
      `SELECT c.category_name, COUNT(DISTINCT pr.project_id) AS total
       FROM dbo.AICategory c
       LEFT JOIN dbo.AISkill s ON s.category_id = c.category_id
       LEFT JOIN dbo.ProjectRequirement r ON r.skill_id = s.skill_id
       LEFT JOIN dbo.Project pr ON pr.project_id = r.project_id
       GROUP BY c.category_name ORDER BY total DESC`);

    const balances = await query(
      `SELECT TOP 8 client_name, organization_name, project_title, freelancer_name, agreed_amount, total_paid, balance_due, service_fee
       FROM dbo.vw_ClientProjectPaymentSummary
       WHERE agreed_amount IS NOT NULL
       ORDER BY balance_due DESC`);

    const recent = await query(
      `SELECT TOP 5 r.report_type, r.generated_at, r.period_start, r.period_end, u.f_name + ' ' + u.l_name AS manager_name
       FROM dbo.ManagerReport r JOIN dbo.UserAccount u ON u.user_id = r.manager_id
       ORDER BY r.generated_at DESC`);

    res.render('dashboard', {
      title: 'Dashboard', kpi, monthly, period, from, to, top, byStatus, byCategory, balances, recent,
    });
  } catch (err) { next(err); }
});

module.exports = router;
