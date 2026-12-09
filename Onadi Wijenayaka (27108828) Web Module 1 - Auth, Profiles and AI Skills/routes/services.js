const express = require('express');
const { query, withTransaction, isConstraintError } = require('../config/db');
const { requireRole } = require('../middleware/auth');
const { isMoney, num } = require('../utils/validate');

const router = express.Router();
router.use(requireRole('freelancer'));

async function loadCatalogue(freelancerId) {
  return query(
    `SELECT sv.service_id, sv.service_name, sv.description, c.category_name, fsv.base_rate
     FROM dbo.AIService sv
     JOIN dbo.AICategory c ON c.category_id = sv.category_id
     LEFT JOIN dbo.FreelancerService fsv ON fsv.service_id = sv.service_id AND fsv.freelancer_id = @id
     ORDER BY c.category_name, sv.service_name`, { id: freelancerId });
}

function groupByCategory(rows) {
  return rows.reduce((groups, row) => {
    (groups[row.category_name] = groups[row.category_name] || []).push(row);
    return groups;
  }, {});
}

router.get('/', async (req, res, next) => {
  try {
    const rows = await loadCatalogue(req.session.user.id);
    res.render('services', { title: 'My AI services', errors: [], groups: groupByCategory(rows) });
  } catch (err) { next(err); }
});

router.post('/', async (req, res, next) => {
  const freelancerId = req.session.user.id;
  try {
    const catalogue = await loadCatalogue(freelancerId);
    const errors = [];
    const wanted = new Map();

    // form fields: service_<id>, rate_<id>
    for (const row of catalogue) {
      if (!req.body[`service_${row.service_id}`]) continue;
      const rate = String(req.body[`rate_${row.service_id}`] || '').trim();
      if (!isMoney(rate) || num(rate) <= 0) errors.push(`Enter a base rate greater than 0 for "${row.service_name}".`);
      wanted.set(row.service_id, num(rate));
    }
    if (errors.length) {
      return res.status(400).render('services', { title: 'My AI services', errors, groups: groupByCategory(catalogue) });
    }

    const current = new Set(catalogue.filter((r) => r.base_rate !== null).map((r) => r.service_id));

    await withTransaction(async (tx) => {
      for (const row of catalogue) {
        const id = row.service_id;
        if (wanted.has(id) && current.has(id)) {
          await query('UPDATE dbo.FreelancerService SET base_rate=@r WHERE freelancer_id=@f AND service_id=@s',
            { r: wanted.get(id), f: freelancerId, s: id }, tx);
        } else if (wanted.has(id)) {
          await query('INSERT INTO dbo.FreelancerService (freelancer_id, service_id, base_rate) VALUES (@f,@s,@r)',
            { f: freelancerId, s: id, r: wanted.get(id) }, tx);
        } else if (current.has(id)) {
          await query('DELETE FROM dbo.FreelancerService WHERE freelancer_id=@f AND service_id=@s', { f: freelancerId, s: id }, tx);
        }
      }
    });

    req.session.flash = { type: 'success', text: `Services saved (${wanted.size} offered).` };
    res.redirect('/services');
  } catch (err) {
    if (isConstraintError(err)) {
      req.session.flash = { type: 'error', text: 'A service could not be saved because it breaks a database rule. Check your rates.' };
      return res.redirect('/services');
    }
    next(err);
  }
});

module.exports = router;
