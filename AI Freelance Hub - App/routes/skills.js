const express = require('express');
const { query, withTransaction, isConstraintError } = require('../config/db');
const { PROFICIENCY } = require('../config/constants');
const { requireRole } = require('../middleware/auth');

const router = express.Router();
router.use(requireRole('freelancer'));

async function loadCatalogue(freelancerId) {
  return query(
    `SELECT s.skill_id, s.skill_name, s.description, c.category_name,
            fs.proficiency_level, fs.years_experience
     FROM dbo.AISkill s
     JOIN dbo.AICategory c ON c.category_id = s.category_id
     LEFT JOIN dbo.FreelancerSkill fs ON fs.skill_id = s.skill_id AND fs.freelancer_id = @id
     ORDER BY c.category_name, s.skill_name`, { id: freelancerId });
}

// groups rows by category name for the page
function groupByCategory(rows) {
  return rows.reduce((groups, row) => {
    (groups[row.category_name] = groups[row.category_name] || []).push(row);
    return groups;
  }, {});
}

router.get('/', async (req, res, next) => {
  try {
    const rows = await loadCatalogue(req.session.user.id);
    res.render('skills', { title: 'My AI skills', errors: [], groups: groupByCategory(rows), PROFICIENCY });
  } catch (err) { next(err); }
});

router.post('/', async (req, res, next) => {
  const freelancerId = req.session.user.id;
  try {
    const catalogue = await loadCatalogue(freelancerId);
    const errors = [];
    const wanted = new Map();

    // form fields: skill_<id>, level_<id>, years_<id>
    for (const row of catalogue) {
      if (!req.body[`skill_${row.skill_id}`]) continue;
      const level = req.body[`level_${row.skill_id}`];
      const years = Number(req.body[`years_${row.skill_id}`]);
      if (!PROFICIENCY.includes(level)) errors.push(`Choose a proficiency level for "${row.skill_name}".`);
      if (!Number.isInteger(years) || years < 0 || years > 50) errors.push(`Years of experience for "${row.skill_name}" must be a whole number from 0 to 50.`);
      wanted.set(row.skill_id, { level, years });
    }
    if (errors.length) {
      return res.status(400).render('skills', { title: 'My AI skills', errors, groups: groupByCategory(catalogue), PROFICIENCY });
    }

    const current = new Set(catalogue.filter((r) => r.proficiency_level !== null).map((r) => r.skill_id));

    await withTransaction(async (tx) => {
      for (const row of catalogue) {
        const id = row.skill_id;
        const want = wanted.get(id);
        if (want && current.has(id)) {
          await query('UPDATE dbo.FreelancerSkill SET proficiency_level=@l, years_experience=@y WHERE freelancer_id=@f AND skill_id=@s',
            { l: want.level, y: want.years, f: freelancerId, s: id }, tx);
        } else if (want) {
          await query('INSERT INTO dbo.FreelancerSkill (freelancer_id, skill_id, proficiency_level, years_experience) VALUES (@f,@s,@l,@y)',
            { f: freelancerId, s: id, l: want.level, y: want.years }, tx);
        } else if (current.has(id)) {
          await query('DELETE FROM dbo.FreelancerSkill WHERE freelancer_id=@f AND skill_id=@s', { f: freelancerId, s: id }, tx);
        }
      }
    });

    req.session.flash = { type: 'success', text: `Skills saved (${wanted.size} selected).` };
    res.redirect('/skills');
  } catch (err) {
    if (isConstraintError(err)) {
      req.session.flash = { type: 'error', text: 'A skill could not be saved because it breaks a database rule. Check your values.' };
      return res.redirect('/skills');
    }
    next(err);
  }
});

module.exports = router;
