const express = require('express');
const { query } = require('../config/db');
const { requireRole } = require('../middleware/auth');

const router = express.Router();
router.use(requireRole('admin', 'manager'));

const TABLES = ['UserAccount', 'Freelancer', 'Client', 'Project', 'Assignment', 'Payment', 'Review', 'Dispute'];

router.get('/', async (req, res, next) => {
  try {
    const table = TABLES.includes(req.query.table) ? req.query.table : null;
    const adminId = parseInt(req.query.admin, 10) || null;

    const rows = await query(
      `SELECT TOP 200 l.audit_id, l.admin_id, l.action_type, l.target_table, l.target_record_id, l.action_details, l.performed_at,
              u.f_name + ' ' + u.l_name AS admin_name, ad.staff_reference
       FROM dbo.AdminAuditLog l
       JOIN dbo.Admin ad ON ad.admin_id = l.admin_id
       JOIN dbo.UserAccount u ON u.user_id = l.admin_id
       WHERE (@tbl IS NULL OR l.target_table = @tbl) AND (@admin IS NULL OR l.admin_id = @admin)
       ORDER BY l.performed_at DESC, l.audit_id DESC`, { tbl: table, admin: adminId });

    const admins = await query(
      `SELECT a.admin_id, u.f_name + ' ' + u.l_name AS name FROM dbo.Admin a
       JOIN dbo.UserAccount u ON u.user_id = a.admin_id ORDER BY u.f_name`);

    res.render('audit', { title: 'Audit log', rows, admins, TABLES, selectedTable: table, selectedAdmin: adminId });
  } catch (err) { next(err); }
});

module.exports = router;
