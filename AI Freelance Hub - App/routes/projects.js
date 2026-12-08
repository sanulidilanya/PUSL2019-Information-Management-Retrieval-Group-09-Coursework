const express = require('express');
const { query } = require('../config/db');
const { requireRole } = require('../middleware/auth');
const { clean, isMoney, num } = require('../utils/validate');

const router = express.Router();

const STATUSES = ['OPEN', 'IN_PROGRESS', 'COMPLETED', 'DRAFT', 'ON_HOLD', 'CANCELLED'];
// statuses a client can pick themselves, the rest are set by assignments and payments
const CLIENT_STATUSES = ['OPEN', 'DRAFT', 'ON_HOLD', 'CANCELLED'];

// browse and filter projects
router.get('/', async (req, res, next) => {
  try {
    const user = req.session.user;
    const categoryId = parseInt(req.query.category_id, 10) || null;
    const status = STATUSES.includes(req.query.status) ? req.query.status : null;
    const mine = user && user.role === 'client' && req.query.mine === '1';

    const projects = await query(
      `SELECT pr.project_id, pr.client_id, pr.project_title, pr.project_description, pr.project_status,
              pr.budget_min, pr.budget_max, pr.deadline, pr.posted_at,
              ISNULL(c.organization_name, u.f_name + ' ' + u.l_name) AS client_name,
              (SELECT COUNT(*) FROM dbo.Proposal p WHERE p.project_id = pr.project_id
                 AND p.proposal_status IN ('SUBMITTED', 'UNDER_REVIEW')) AS waiting,
              (SELECT COUNT(*) FROM dbo.Assignment a JOIN dbo.Proposal p ON p.proposal_id = a.proposal_id
                WHERE p.project_id = pr.project_id AND a.assignment_status <> 'CANCELLED') AS assigned
       FROM dbo.Project pr
       JOIN dbo.Client c ON c.client_id = pr.client_id
       JOIN dbo.UserAccount u ON u.user_id = c.client_id
       WHERE (@status IS NULL OR pr.project_status = @status)
         AND (@cat IS NULL OR EXISTS (SELECT 1 FROM dbo.ProjectRequirement r JOIN dbo.AISkill s ON s.skill_id = r.skill_id
                                      WHERE r.project_id = pr.project_id AND s.category_id = @cat))
         AND (@me IS NULL OR pr.client_id = @me)
         AND (pr.project_status <> 'DRAFT' OR pr.client_id = @viewer)
       ORDER BY pr.posted_at DESC`,
      { status, cat: categoryId, me: mine ? user.id : null, viewer: user ? user.id : -1 });

    const categories = await query('SELECT category_id, category_name FROM dbo.AICategory ORDER BY category_name');
    const skillRows = await query(
      `SELECT r.project_id, s.skill_name, r.requirement_level, r.minimum_proficiency
       FROM dbo.ProjectRequirement r JOIN dbo.AISkill s ON s.skill_id = r.skill_id
       ORDER BY r.requirement_level, s.skill_name`);

    const skillsByProject = {};
    for (const row of skillRows) {
      (skillsByProject[row.project_id] = skillsByProject[row.project_id] || []).push(row);
    }

    res.render('projects', {
      title: 'Projects', projects, categories, skillsByProject, CLIENT_STATUSES,
      selectedCategory: categoryId, selectedStatus: status, mine,
    });
  } catch (err) { next(err); }
});

// post a new project (client only)
async function formData() {
  return query(
    `SELECT s.skill_id, s.skill_name, c.category_name
     FROM dbo.AISkill s JOIN dbo.AICategory c ON c.category_id = s.category_id
     ORDER BY c.category_name, s.skill_name`);
}

function groupByCategory(rows) {
  return rows.reduce((groups, row) => {
    (groups[row.category_name] = groups[row.category_name] || []).push(row);
    return groups;
  }, {});
}

router.get('/new', requireRole('client'), async (req, res, next) => {
  try {
    const skills = await formData();
    res.render('project-new', { title: 'Post a project', groups: groupByCategory(skills), errors: [], form: { skill_ids: [] } });
  } catch (err) { next(err); }
});

router.post('/new', requireRole('client'), async (req, res, next) => {
  const b = req.body;
  const form = {
    project_title: clean(b.project_title),
    project_description: clean(b.project_description),
    budget_min: clean(b.budget_min),
    budget_max: clean(b.budget_max),
    deadline: clean(b.deadline),
    project_status: b.project_status === 'DRAFT' ? 'DRAFT' : 'OPEN',
    requirement_level: b.requirement_level === 'PREFERRED' ? 'PREFERRED' : 'MUST_HAVE',
    minimum_proficiency: ['BEGINNER', 'INTERMEDIATE', 'ADVANCED', 'EXPERT'].includes(b.minimum_proficiency) ? b.minimum_proficiency : 'INTERMEDIATE',
    skill_ids: [].concat(b.skill_ids || []).map((x) => parseInt(x, 10)).filter((x) => x > 0),
  };

  const errors = [];
  if (!form.project_title) errors.push('Give the project a title.');
  if (form.project_title.length > 200) errors.push('Title must be 200 characters or fewer.');
  if (form.project_description.length < 20) errors.push('Description needs at least 20 characters.');
  if (form.budget_min && !isMoney(form.budget_min)) errors.push('Minimum budget must be a number like 100000.');
  if (form.budget_max && !isMoney(form.budget_max)) errors.push('Maximum budget must be a number like 300000.');
  if (form.budget_min && form.budget_max && num(form.budget_max) < num(form.budget_min)) errors.push('Maximum budget can not be less than the minimum.');
  if (form.deadline && !/^\d{4}-\d{2}-\d{2}$/.test(form.deadline)) errors.push('Pick a valid deadline.');
  if (form.deadline && form.deadline < new Date().toISOString().slice(0, 10)) errors.push('Deadline can not be in the past.');
  if (!form.skill_ids.length) errors.push('Tick at least one required skill.');

  try {
    if (errors.length) {
      const skills = await formData();
      return res.status(400).render('project-new', { title: 'Post a project', groups: groupByCategory(skills), errors, form });
    }

    // uses Sonal's stored procedure, it adds the project and the skills in one transaction
    const rows = await query(
      `EXEC dbo.sp_RegisterProjectWithSkills
         @client_id = @client, @project_title = @title, @project_description = @descr,
         @skill_ids = @skills, @budget_min = @bmin, @budget_max = @bmax, @deadline = @deadline,
         @minimum_proficiency = @prof, @requirement_level = @level, @project_status = @status`,
      {
        client: req.session.user.id, title: form.project_title, descr: form.project_description,
        skills: form.skill_ids.join(','), bmin: form.budget_min ? num(form.budget_min) : null,
        bmax: form.budget_max ? num(form.budget_max) : null, deadline: form.deadline || null,
        prof: form.minimum_proficiency, level: form.requirement_level, status: form.project_status,
      });

    req.session.flash = {
      type: 'success',
      text: form.project_status === 'DRAFT'
        ? `"${form.project_title}" saved as a draft. Only you can see it.`
        : `"${form.project_title}" is posted. Freelancers can send proposals now.`,
    };
    res.redirect('/projects?mine=1' + (rows.length ? '#p' + rows[0].project_id : ''));
  } catch (err) {
    if (err.number >= 50010 && err.number <= 50013) {
      const skills = await formData().catch(() => []);
      return res.status(400).render('project-new', { title: 'Post a project', groups: groupByCategory(skills), errors: [err.message], form });
    }
    next(err);
  }
});

// client changes the status of their own project
router.post('/:id/status', requireRole('client'), async (req, res, next) => {
  try {
    const id = parseInt(req.params.id, 10);
    const status = req.body.project_status;
    if (!CLIENT_STATUSES.includes(status)) {
      req.session.flash = { type: 'error', text: 'That status can not be set by hand.' };
      return res.redirect('/projects?mine=1');
    }

    // only before a freelancer is assigned, after that tracking and payments handle it
    // cancelling also rejects the proposals still waiting
    const rows = await query(
      `UPDATE dbo.Project SET project_status = @status
       WHERE project_id = @id AND client_id = @me
         AND project_status IN ('OPEN', 'DRAFT', 'ON_HOLD')
         AND NOT EXISTS (SELECT 1 FROM dbo.Assignment a JOIN dbo.Proposal p ON p.proposal_id = a.proposal_id
                         WHERE p.project_id = @id AND a.assignment_status <> 'CANCELLED');
       DECLARE @n INT = @@ROWCOUNT;
       IF @n > 0 AND @status = 'CANCELLED'
         UPDATE dbo.Proposal SET proposal_status = 'REJECTED'
         WHERE project_id = @id AND proposal_status IN ('SUBMITTED', 'UNDER_REVIEW');
       SELECT @n AS n;`,
      { status, id, me: req.session.user.id });

    req.session.flash = rows[0].n
      ? { type: 'success', text: 'Project status updated.' }
      : { type: 'error', text: 'You can only change the status of your own projects before a freelancer is assigned.' };
    res.redirect('/projects?mine=1#p' + id);
  } catch (err) { next(err); }
});

module.exports = router;
