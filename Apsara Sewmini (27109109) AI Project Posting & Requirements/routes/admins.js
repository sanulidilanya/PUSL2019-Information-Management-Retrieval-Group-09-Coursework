const express = require('express');
const bcrypt = require('bcryptjs');
const { query, withTransaction, isDuplicateKey } = require('../config/db');
const { requireRole } = require('../middleware/auth');
const { clean, isEmail, isPhone, orNull } = require('../utils/validate');
const { logAction } = require('../utils/audit');

const router = express.Router();
router.use(requireRole('admin', 'manager'));

async function loadAdmins() {
  return query(
    `SELECT a.admin_id, a.staff_reference, u.f_name, u.l_name, u.email, u.phone_number, u.created_at,
            (SELECT COUNT(*) FROM dbo.AdminAuditLog l WHERE l.admin_id = a.admin_id) AS actions,
            (SELECT COUNT(*) FROM dbo.Dispute d WHERE d.admin_id = a.admin_id) AS disputes,
            (SELECT MAX(performed_at) FROM dbo.AdminAuditLog l WHERE l.admin_id = a.admin_id) AS last_action
     FROM dbo.Admin a JOIN dbo.UserAccount u ON u.user_id = a.admin_id
     ORDER BY a.staff_reference`);
}

// next free staff reference like ADM-011
function nextReference(admins) {
  const nums = admins.map((a) => parseInt(String(a.staff_reference).replace(/\D/g, ''), 10) || 0);
  const n = (nums.length ? Math.max(...nums) : 0) + 1;
  return 'ADM-' + String(n).padStart(3, '0');
}

router.get('/', async (req, res, next) => {
  try {
    const admins = await loadAdmins();
    res.render('admins', { title: 'Admins', admins, errors: [], form: {}, nextRef: nextReference(admins) });
  } catch (err) { next(err); }
});

// only an admin can add another admin
router.post('/', requireRole('admin'), async (req, res, next) => {
  const b = req.body;
  const form = {
    f_name: clean(b.f_name), l_name: clean(b.l_name), email: clean(b.email),
    phone_number: clean(b.phone_number), staff_reference: clean(b.staff_reference).toUpperCase(),
  };
  const errors = [];
  if (!form.f_name || !form.l_name) errors.push('First and last name are required.');
  if (!isEmail(form.email)) errors.push('Enter a valid email address.');
  if (form.phone_number && !isPhone(form.phone_number)) errors.push('Enter a valid phone number.');
  if (!/^ADM-\d{3,}Rs./.test(form.staff_reference)) errors.push('Staff reference should look like ADM-011.');
  if (!b.password || b.password.length < 8) errors.push('Password must be at least 8 characters.');

  try {
    if (errors.length) {
      const admins = await loadAdmins();
      return res.status(400).render('admins', { title: 'Admins', admins, errors, form, nextRef: nextReference(admins) });
    }

    const hash = await bcrypt.hash(b.password, 10);
    const newId = await withTransaction(async (tx) => {
      const created = await query(
        `INSERT INTO dbo.UserAccount (email, password_hash, f_name, l_name, phone_number, created_at)
         OUTPUT INSERTED.user_id
         VALUES (@email, @hash, @f, @l, @phone, SYSDATETIME())`,
        { email: form.email, hash, f: form.f_name, l: form.l_name, phone: orNull(form.phone_number) }, tx);
      const id = created[0].user_id;
      await query('INSERT INTO dbo.Admin (admin_id, staff_reference) VALUES (@id, @ref)', { id, ref: form.staff_reference }, tx);
      return id;
    });

    await logAction(req.session.user, 'ADD_ADMIN', 'UserAccount', newId, `Added Rs.{form.f_name} Rs.{form.l_name} as Rs.{form.staff_reference}`);
    req.session.flash = { type: 'success', text: `Rs.{form.f_name} is now an admin (Rs.{form.staff_reference}).` };
    res.redirect('/admins');
  } catch (err) {
    if (isDuplicateKey(err)) {
      const admins = await loadAdmins();
      return res.status(409).render('admins', { title: 'Admins', admins, errors: ['That email or staff reference is already used.'], form, nextRef: nextReference(admins) });
    }
    next(err);
  }
});

module.exports = router;
