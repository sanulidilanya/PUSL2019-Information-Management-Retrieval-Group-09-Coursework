const express = require('express');
const { query } = require('../config/db');
const { requireRole } = require('../middleware/auth');
const { logAction } = require('../utils/audit');
const { isMoney, num } = require('../utils/validate');

const rs = (v) => 'Rs. ' + Number(v).toLocaleString('en-US', { minimumFractionDigits: Number(v) % 1 ? 2 : 0, maximumFractionDigits: 2 });

const router = express.Router();
router.use(requireRole('client', 'freelancer', 'admin', 'manager'));

const METHODS = ['CARD', 'BANK_TRANSFER', 'WALLET', 'OTHER'];
const STATUSES = ['PENDING', 'PAID', 'FAILED', 'REFUNDED', 'CANCELLED'];

// which rows a user can see
function scope(user) {
  if (user.role === 'client') return 'pr.client_id = @me';
  if (user.role === 'freelancer') return 'p.freelancer_id = @me';
  return '1 = 1';
}

router.get('/', async (req, res, next) => {
  try {
    const user = req.session.user;
    const status = STATUSES.includes(req.query.status) ? req.query.status : null;

    const assignments = await query(
      `SELECT a.assignment_id, a.agreed_amount, a.assignment_status, pr.project_title, f.display_name,
              ISNULL(c.organization_name, u.f_name + ' ' + u.l_name) AS client_name,
              ISNULL(SUM(CASE WHEN pay.payment_status = 'PAID' THEN pay.amount END), 0) AS paid,
              ISNULL(SUM(CASE WHEN pay.payment_status = 'PENDING' THEN pay.amount END), 0) AS pending,
              ISNULL(SUM(CASE WHEN pay.payment_status = 'PAID' THEN dbo.fn_CalculateServiceFee(pay.amount) END), 0) AS fees
       FROM dbo.Assignment a
       JOIN dbo.Proposal p ON p.proposal_id = a.proposal_id
       JOIN dbo.Project pr ON pr.project_id = p.project_id
       JOIN dbo.Freelancer f ON f.freelancer_id = p.freelancer_id
       JOIN dbo.Client c ON c.client_id = pr.client_id
       JOIN dbo.UserAccount u ON u.user_id = c.client_id
       LEFT JOIN dbo.Payment pay ON pay.assignment_id = a.assignment_id
       WHERE ${scope(user)}
       GROUP BY a.assignment_id, a.agreed_amount, a.assignment_status, pr.project_title, f.display_name,
                c.organization_name, u.f_name, u.l_name
       ORDER BY a.assignment_id`, { me: user.id });

    const payments = await query(
      `SELECT pay.payment_id, pay.assignment_id, pay.amount, pay.payment_method, pay.payment_status,
              pay.payment_date, pay.created_at, pay.transaction_reference,
              dbo.fn_CalculateServiceFee(pay.amount) AS fee,
              pr.project_title, f.display_name, pr.client_id,
              ISNULL(c.organization_name, u.f_name + ' ' + u.l_name) AS client_name
       FROM dbo.Payment pay
       JOIN dbo.Assignment a ON a.assignment_id = pay.assignment_id
       JOIN dbo.Proposal p ON p.proposal_id = a.proposal_id
       JOIN dbo.Project pr ON pr.project_id = p.project_id
       JOIN dbo.Freelancer f ON f.freelancer_id = p.freelancer_id
       JOIN dbo.Client c ON c.client_id = pr.client_id
       JOIN dbo.UserAccount u ON u.user_id = c.client_id
       WHERE ${scope(user)} AND (@status IS NULL OR pay.payment_status = @status)
       ORDER BY pay.created_at DESC, pay.payment_id DESC`, { me: user.id, status });

    // totals for the boxes at the top
    const sum = (key) => assignments.reduce((t, x) => t + Number(x[key]), 0);
    const totals = {
      paid: sum('paid'),
      fees: sum('fees'),
      pending: sum('pending'),
      owed: assignments.filter((x) => x.assignment_status !== 'CANCELLED')
        .reduce((t, x) => t + Math.max(0, Number(x.agreed_amount) - Number(x.paid) - Number(x.pending)), 0),
    };

    res.render('payments', {
      title: 'Payments', assignments, payments, totals, METHODS, STATUSES, selectedStatus: status, role: user.role,
    });
  } catch (err) { next(err); }
});

// client (or admin/manager) records a payment, it starts as PENDING
router.post('/', requireRole('client', 'admin', 'manager'), async (req, res, next) => {
  const user = req.session.user;
  const id = parseInt(req.body.assignment_id, 10);
  const typed = String(req.body.amount || '').trim();
  const amount = num(typed);
  const method = req.body.payment_method;

  try {
    if (!id || !isMoney(typed) || !(amount > 0) || !METHODS.includes(method)) {
      req.session.flash = { type: 'error', text: 'Choose an assignment, a payment method and an amount above 0.' };
      return res.redirect('/payments');
    }

    const rows = await query(
      `SELECT a.agreed_amount, a.assignment_status,
              a.agreed_amount - ISNULL((SELECT SUM(amount) FROM dbo.Payment
                 WHERE assignment_id = a.assignment_id AND payment_status IN ('PENDING', 'PAID')), 0) AS remaining
       FROM dbo.Assignment a
       JOIN dbo.Proposal p ON p.proposal_id = a.proposal_id
       JOIN dbo.Project pr ON pr.project_id = p.project_id
       WHERE a.assignment_id = @id AND ${scope(user)}`, { id, me: user.id });
    const a = rows[0];

    if (!a) {
      req.session.flash = { type: 'error', text: 'Assignment not found.' };
    } else if (a.assignment_status === 'CANCELLED' || a.assignment_status === 'COMPLETED') {
      req.session.flash = { type: 'error', text: 'This assignment is already ' + a.assignment_status.toLowerCase() + '.' };
    } else if (amount > Number(a.remaining) + 0.001) {
      req.session.flash = { type: 'error', text: `That is more than what is left to pay (${rs(a.remaining)}).` };
    } else {
      await query(
        `INSERT INTO dbo.Payment (assignment_id, amount, payment_method, payment_status)
         VALUES (@id, @amount, @method, 'PENDING')`, { id, amount, method });
      const fee = Math.round(amount * 10) / 100;
      req.session.flash = { type: 'success', text: `Payment of ${rs(amount)} recorded as pending. Platform fee: ${rs(fee)}.` };
    }
    res.redirect('/payments');
  } catch (err) {
    if (isOverpay(err)) {
      req.session.flash = { type: 'error', text: 'Payment total would be more than the agreed amount.' };
      return res.redirect('/payments');
    }
    next(err);
  }
});

// Sonal's payment trigger throws 50001 when the total goes over the agreed amount
function isOverpay(err) {
  return err && (err.number === 50001 || err.number === 3609 || /agreed amount/i.test(err.message || ''));
}

// PENDING -> PAID or FAILED, PAID -> REFUNDED (refund is admin/manager only)
router.post('/:id/status', async (req, res, next) => {
  const user = req.session.user;
  const id = parseInt(req.params.id, 10);
  const status = req.body.new_status;

  try {
    if (user.role === 'freelancer') {
      req.session.flash = { type: 'error', text: 'Only the client can update a payment.' };
      return res.redirect('/payments');
    }
    const from = status === 'REFUNDED' ? 'PAID' : 'PENDING';
    if (!['PAID', 'FAILED', 'REFUNDED'].includes(status) || (status === 'REFUNDED' && user.role === 'client')) {
      req.session.flash = { type: 'error', text: 'That change is not allowed.' };
      return res.redirect('/payments');
    }

    const rows = await query(
      `UPDATE pay SET pay.payment_status = @status,
              pay.payment_date = CASE WHEN @status = 'REFUNDED' THEN pay.payment_date ELSE SYSDATETIME() END,
              pay.transaction_reference = CASE WHEN @status = 'PAID'
                THEN 'TXN-' + FORMAT(SYSDATETIME(), 'yyyyMMdd') + '-' + CAST(pay.payment_id AS NVARCHAR(20))
                ELSE pay.transaction_reference END
       FROM dbo.Payment pay
       JOIN dbo.Assignment a ON a.assignment_id = pay.assignment_id
       JOIN dbo.Proposal p ON p.proposal_id = a.proposal_id
       JOIN dbo.Project pr ON pr.project_id = p.project_id
       WHERE pay.payment_id = @id AND pay.payment_status = @from AND ${scope(user)};
       SELECT @@ROWCOUNT AS n;`, { status, from, id, me: user.id });

    if (!rows[0].n) {
      req.session.flash = { type: 'error', text: 'That payment can not be changed now.' };
      return res.redirect('/payments');
    }

    // the trigger marks the assignment and project COMPLETED once everything is paid
    const done = await query(
      `SELECT a.assignment_status, pr.project_title FROM dbo.Payment pay
       JOIN dbo.Assignment a ON a.assignment_id = pay.assignment_id
       JOIN dbo.Proposal p ON p.proposal_id = a.proposal_id
       JOIN dbo.Project pr ON pr.project_id = p.project_id
       WHERE pay.payment_id = @id`, { id });

    await logAction(user, status === 'REFUNDED' ? 'REFUND_PAYMENT' : 'UPDATE_PAYMENT', 'Payment', id, 'Marked ' + status);

    let text = 'Payment #' + id + ' marked ' + status.toLowerCase() + '.';
    if (status === 'PAID' && done[0] && done[0].assignment_status === 'COMPLETED') {
      text += ` "${done[0].project_title}" is fully paid and now completed.`;
    }
    req.session.flash = { type: 'success', text };
    res.redirect('/payments');
  } catch (err) {
    if (isOverpay(err)) {
      req.session.flash = { type: 'error', text: 'Payment total would be more than the agreed amount.' };
      return res.redirect('/payments');
    }
    next(err);
  }
});

module.exports = router;
