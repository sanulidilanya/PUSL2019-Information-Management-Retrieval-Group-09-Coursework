const express = require('express');
const { query } = require('../config/db');
const { requireRole } = require('../middleware/auth');
const { clean } = require('../utils/validate');
const { logAction } = require('../utils/audit');

const router = express.Router();
router.use(requireRole('client', 'freelancer', 'admin', 'manager'));

const REASONS = ['Payment delay', 'Missed milestone', 'Late delivery', 'Quality issue', 'Scope change', 'Late feedback', 'Communication', 'Other'];
const STATUSES = ['OPEN', 'UNDER_REVIEW', 'ESCALATED', 'RESOLVED', 'REJECTED'];

// assignments this user is part of
async function myAssignments(user) {
  return query(
    `SELECT a.assignment_id, a.assignment_status, pr.project_title, f.display_name,
            ISNULL(c.organization_name, u.f_name + ' ' + u.l_name) AS client_name
     FROM dbo.Assignment a
     JOIN dbo.Proposal p ON p.proposal_id = a.proposal_id
     JOIN dbo.Project pr ON pr.project_id = p.project_id
     JOIN dbo.Freelancer f ON f.freelancer_id = p.freelancer_id
     JOIN dbo.Client c ON c.client_id = pr.client_id
     JOIN dbo.UserAccount u ON u.user_id = c.client_id
     WHERE a.assignment_status <> 'CANCELLED'
       AND ${user.role === 'client' ? 'pr.client_id = @me' : 'p.freelancer_id = @me'}
     ORDER BY a.assignment_id DESC`, { me: user.id });
}

router.get('/', async (req, res, next) => {
  try {
    const user = req.session.user;
    const isStaff = user.role === 'admin' || user.role === 'manager';
    const status = STATUSES.includes(req.query.status) ? req.query.status : null;

    const disputes = await query(
      `SELECT d.dispute_id, d.assignment_id, d.dispute_reason, d.description, d.dispute_status, d.resolution_notes,
              d.created_at, d.resolved_at, d.admin_id, pr.project_title, f.display_name,
              ISNULL(c.organization_name, cu.f_name + ' ' + cu.l_name) AS client_name,
              ru.f_name + ' ' + ru.l_name AS raised_by, d.raised_by_user_id,
              au.f_name + ' ' + au.l_name AS admin_name
       FROM dbo.Dispute d
       JOIN dbo.Assignment a ON a.assignment_id = d.assignment_id
       JOIN dbo.Proposal p ON p.proposal_id = a.proposal_id
       JOIN dbo.Project pr ON pr.project_id = p.project_id
       JOIN dbo.Freelancer f ON f.freelancer_id = p.freelancer_id
       JOIN dbo.Client c ON c.client_id = pr.client_id
       JOIN dbo.UserAccount cu ON cu.user_id = c.client_id
       JOIN dbo.UserAccount ru ON ru.user_id = d.raised_by_user_id
       LEFT JOIN dbo.UserAccount au ON au.user_id = d.admin_id
       WHERE (@staff = 1 OR pr.client_id = @me OR p.freelancer_id = @me)
         AND (@status IS NULL OR d.dispute_status = @status)
       ORDER BY CASE d.dispute_status WHEN 'ESCALATED' THEN 1 WHEN 'OPEN' THEN 2 WHEN 'UNDER_REVIEW' THEN 3 ELSE 4 END,
                d.created_at DESC`,
      { me: user.id, staff: isStaff ? 1 : 0, status });

    const counts = {};
    STATUSES.forEach((s) => { counts[s] = 0; });
    if (!status) disputes.forEach((d) => { counts[d.dispute_status] += 1; });

    const assignments = isStaff ? [] : await myAssignments(user);

    res.render('disputes', {
      title: 'Disputes', disputes, assignments, counts, REASONS, STATUSES, isStaff, role: user.role,
      selectedStatus: status, me: String(user.id), pick: parseInt(req.query.assignment, 10) || null,
    });
  } catch (err) { next(err); }
});

// client or freelancer raises a dispute
router.post('/', requireRole('client', 'freelancer'), async (req, res, next) => {
  const user = req.session.user;
  const id = parseInt(req.body.assignment_id, 10);
  const reason = req.body.dispute_reason;
  const description = clean(req.body.description);

  try {
    const mine = (await myAssignments(user)).find((a) => Number(a.assignment_id) === id);
    let error = null;
    if (!mine) error = 'Pick one of your own jobs.';
    else if (!REASONS.includes(reason)) error = 'Pick a reason.';
    else if (description.length < 20) error = 'Tell us a bit more, at least 20 characters.';
    else if (description.length > 2000) error = 'Description must be 2000 characters or fewer.';

    if (!error) {
      const open = await query(
        `SELECT 1 AS x FROM dbo.Dispute WHERE assignment_id = @id AND raised_by_user_id = @me
           AND dispute_status IN ('OPEN', 'UNDER_REVIEW', 'ESCALATED')`, { id, me: user.id });
      if (open.length) error = 'You already have an open dispute on this job. An admin will get back to you.';
    }
    if (error) {
      req.session.flash = { type: 'error', text: error };
      return res.redirect('/disputes' + (id ? '?assignment=' + id : ''));
    }

    await query(
      `INSERT INTO dbo.Dispute (assignment_id, raised_by_user_id, dispute_reason, description)
       VALUES (@id, @me, @reason, @descr)`, { id, me: user.id, reason, descr: description });
    req.session.flash = { type: 'success', text: `Dispute raised for "${mine.project_title}". An admin will look at it.` };
    res.redirect('/disputes');
  } catch (err) { next(err); }
});

// admin actions: take, escalate, resolve, reject
const ACTIONS = {
  take: { from: ['OPEN'], to: 'UNDER_REVIEW', log: 'TAKE_DISPUTE', done: 'You are now handling dispute #' },
  escalate: { from: ['OPEN', 'UNDER_REVIEW'], to: 'ESCALATED', log: 'ESCALATE_DISPUTE', done: 'Escalated dispute #' },
  resolve: { from: ['OPEN', 'UNDER_REVIEW', 'ESCALATED'], to: 'RESOLVED', log: 'RESOLVE_DISPUTE', done: 'Resolved dispute #', notes: true },
  reject: { from: ['OPEN', 'UNDER_REVIEW', 'ESCALATED'], to: 'REJECTED', log: 'REJECT_DISPUTE', done: 'Rejected dispute #', notes: true },
};

router.post('/:id/:action', requireRole('admin'), async (req, res, next) => {
  const user = req.session.user;
  const id = parseInt(req.params.id, 10);
  const act = ACTIONS[req.params.action];
  const notes = clean(req.body.resolution_notes);

  try {
    if (!act) return res.status(404).render('error', { title: 'Not found', message: 'Page not found.' });
    if (act.notes && notes.length < 10) {
      req.session.flash = { type: 'error', text: 'Write a short note on what was decided (at least 10 characters).' };
      return res.redirect('/disputes#d' + id);
    }

    const rows = await query(
      `UPDATE dbo.Dispute
       SET dispute_status = @to,
           admin_id = ISNULL(admin_id, @me),
           resolution_notes = CASE WHEN @notes = '' THEN resolution_notes ELSE @notes END,
           resolved_at = CASE WHEN @to IN ('RESOLVED', 'REJECTED') THEN SYSDATETIME() ELSE resolved_at END
       WHERE dispute_id = @id AND dispute_status IN (${act.from.map((s) => `'${s}'`).join(', ')});
       SELECT @@ROWCOUNT AS n;`,
      { to: act.to, me: user.id, notes, id });

    if (!rows[0].n) {
      req.session.flash = { type: 'error', text: 'That dispute can not be changed now.' };
      return res.redirect('/disputes');
    }
    await logAction(user, act.log, 'Dispute', id, notes || null);
    req.session.flash = { type: 'success', text: act.done + id + '.' };
    res.redirect('/disputes#d' + id);
  } catch (err) { next(err); }
});

module.exports = router;
