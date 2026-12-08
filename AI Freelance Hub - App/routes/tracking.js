const express = require('express');
const { query } = require('../config/db');
const { requireRole } = require('../middleware/auth');

const router = express.Router();
router.use(requireRole('freelancer', 'client', 'admin', 'manager'));

router.get('/', async (req, res, next) => {
  try {
    const user = req.session.user;

    // admin and manager see all rows
    let where = '1 = 1';
    if (user.role === 'freelancer') where = 'p.freelancer_id = @me';
    if (user.role === 'client') where = 'pr.client_id = @me';

    const rows = await query(
      `SELECT a.assignment_id, a.assignment_status, a.start_date, a.expected_end_date, a.completed_at, a.agreed_amount,
              pr.project_id, pr.project_title, f.freelancer_id, f.display_name,
              ISNULL(c.organization_name, u.f_name + ' ' + u.l_name) AS client_name,
              (SELECT ISNULL(SUM(amount), 0) FROM dbo.Payment pay
                WHERE pay.assignment_id = a.assignment_id AND pay.payment_status = 'PAID') AS paid
       FROM dbo.Assignment a
       JOIN dbo.Proposal p ON p.proposal_id = a.proposal_id
       JOIN dbo.Project pr ON pr.project_id = p.project_id
       JOIN dbo.Freelancer f ON f.freelancer_id = p.freelancer_id
       JOIN dbo.Client c ON c.client_id = pr.client_id
       JOIN dbo.UserAccount u ON u.user_id = c.client_id
       WHERE ${where}
       ORDER BY CASE a.assignment_status WHEN 'IN_PROGRESS' THEN 1 WHEN 'NOT_STARTED' THEN 2
                WHEN 'ON_HOLD' THEN 3 WHEN 'COMPLETED' THEN 4 ELSE 5 END, a.start_date DESC`,
      { me: user.id });

    const count = (s) => rows.filter((r) => r.assignment_status === s).length;
    const stats = {
      active: count('IN_PROGRESS'),
      pending: count('NOT_STARTED'),
      completed: count('COMPLETED'),
      onHold: count('ON_HOLD') + count('CANCELLED'),
    };

    // open projects for clients, waiting proposals count for freelancers
    let open = [];
    if (user.role !== 'freelancer') {
      open = await query(
        `SELECT pr.project_id, pr.project_title, pr.posted_at, pr.deadline,
                (SELECT COUNT(*) FROM dbo.Proposal p
                  WHERE p.project_id = pr.project_id AND p.proposal_status IN ('SUBMITTED', 'UNDER_REVIEW')) AS waiting
         FROM dbo.Project pr
         WHERE pr.project_status = 'OPEN' AND (${user.role === 'client' ? 'pr.client_id = @me' : '1 = 1'})
         ORDER BY pr.posted_at DESC`, { me: user.id });
    } else {
      open = await query(
        `SELECT COUNT(*) AS n FROM dbo.Proposal
         WHERE freelancer_id = @me AND proposal_status IN ('SUBMITTED', 'UNDER_REVIEW')`, { me: user.id });
    }

    res.render('tracking', { title: 'Project tracking', rows, stats, open, role: user.role });
  } catch (err) { next(err); }
});

// freelancer starts work on an assignment
router.post('/:id/start', requireRole('freelancer'), async (req, res, next) => {
  try {
    const done = await query(
      `UPDATE a SET a.assignment_status = 'IN_PROGRESS', a.start_date = ISNULL(a.start_date, CAST(GETDATE() AS DATE))
       FROM dbo.Assignment a JOIN dbo.Proposal p ON p.proposal_id = a.proposal_id
       WHERE a.assignment_id = @id AND p.freelancer_id = @me AND a.assignment_status IN ('NOT_STARTED', 'ON_HOLD');
       SELECT @@ROWCOUNT AS n;`,
      { id: parseInt(req.params.id, 10), me: req.session.user.id });
    req.session.flash = done[0].n
      ? { type: 'success', text: 'Marked as in progress.' }
      : { type: 'error', text: 'That assignment can not be started.' };
    res.redirect('/tracking');
  } catch (err) { next(err); }
});

module.exports = router;
