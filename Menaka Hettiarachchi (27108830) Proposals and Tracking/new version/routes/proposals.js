const express = require('express');
const { query, isDuplicateKey } = require('../config/db');
const { requireRole } = require('../middleware/auth');
const { clean, isMoney, num } = require('../utils/validate');

const router = express.Router();

// freelancer - send a proposal

async function openProjects() {
  return query(
    `SELECT pr.project_id, pr.project_title, pr.budget_min, pr.budget_max, pr.deadline, pr.posted_at,
            ISNULL(c.organization_name, u.f_name + ' ' + u.l_name) AS client_name,
            (SELECT STRING_AGG(s.skill_name, ', ') FROM dbo.ProjectRequirement r
               JOIN dbo.AISkill s ON s.skill_id = r.skill_id WHERE r.project_id = pr.project_id) AS skill_list
     FROM dbo.Project pr
     JOIN dbo.Client c ON c.client_id = pr.client_id
     JOIN dbo.UserAccount u ON u.user_id = c.client_id
     WHERE pr.project_status = 'OPEN'
     ORDER BY pr.posted_at DESC`);
}

async function loadProject(id) {
  const rows = await query(
    `SELECT pr.project_id, pr.project_title, pr.project_description, pr.project_status,
            pr.budget_min, pr.budget_max, pr.deadline,
            ISNULL(c.organization_name, u.f_name + ' ' + u.l_name) AS client_name
     FROM dbo.Project pr
     JOIN dbo.Client c ON c.client_id = pr.client_id
     JOIN dbo.UserAccount u ON u.user_id = c.client_id
     WHERE pr.project_id = @id`, { id });
  if (!rows.length) return null;
  const project = rows[0];
  project.skills = await query(
    `SELECT s.skill_name, r.requirement_level, r.minimum_proficiency
     FROM dbo.ProjectRequirement r JOIN dbo.AISkill s ON s.skill_id = r.skill_id
     WHERE r.project_id = @id ORDER BY r.requirement_level, s.skill_name`, { id });
  return project;
}

router.get('/new', requireRole('freelancer'), async (req, res, next) => {
  try {
    const id = parseInt(req.query.project, 10);
    if (!id) {
      const projects = await openProjects();
      return res.render('proposal-projects', { title: 'Send a proposal', projects });
    }
    const project = await loadProject(id);
    if (!project) return res.status(404).render('error', { title: 'Not found', message: 'Project not found.' });
    res.render('proposal-new', { title: 'Send a proposal', project, errors: [], form: {} });
  } catch (err) { next(err); }
});

router.post('/new', requireRole('freelancer'), async (req, res, next) => {
  const freelancerId = req.session.user.id;
  const projectId = parseInt(req.body.project_id, 10);
  const form = {
    cover_letter: clean(req.body.cover_letter),
    proposed_amount: clean(req.body.proposed_amount),
    estimated_days: clean(req.body.estimated_days),
  };

  try {
    const project = projectId ? await loadProject(projectId) : null;
    if (!project) return res.status(404).render('error', { title: 'Not found', message: 'Project not found.' });

    const errors = [];
    if (project.project_status !== 'OPEN') errors.push('This project is not taking proposals any more.');
    if (form.cover_letter.length < 20) errors.push('Cover letter needs at least 20 characters.');
    if (form.cover_letter.length > 2000) errors.push('Cover letter must be 2000 characters or fewer.');
    if (!isMoney(form.proposed_amount) || num(form.proposed_amount) <= 0) errors.push('Enter an amount greater than 0, like 150000.');
    const days = Number(form.estimated_days);
    if (!Number.isInteger(days) || days < 1 || days > 365) errors.push('Estimated days must be a whole number from 1 to 365.');

    if (errors.length) return res.status(400).render('proposal-new', { title: 'Send a proposal', project, errors, form });

    await query(
      `INSERT INTO dbo.Proposal (project_id, freelancer_id, cover_letter, proposed_amount, estimated_days)
       VALUES (@p, @f, @c, @a, @d)`,
      { p: projectId, f: freelancerId, c: form.cover_letter, a: num(form.proposed_amount), d: days });

    req.session.flash = { type: 'success', text: `Proposal sent for "${project.project_title}".` };
    res.redirect('/proposals/mine');
  } catch (err) {
    if (isDuplicateKey(err)) {
      req.session.flash = { type: 'error', text: 'You already sent a proposal for this project.' };
      return res.redirect('/proposals/mine');
    }
    next(err);
  }
});

// freelancer - my proposals

router.get('/mine', requireRole('freelancer'), async (req, res, next) => {
  try {
    const proposals = await query(
      `SELECT p.proposal_id, p.proposed_amount, p.estimated_days, p.proposal_status, p.submitted_at,
              pr.project_id, pr.project_title,
              ISNULL(c.organization_name, u.f_name + ' ' + u.l_name) AS client_name
       FROM dbo.Proposal p
       JOIN dbo.Project pr ON pr.project_id = p.project_id
       JOIN dbo.Client c ON c.client_id = pr.client_id
       JOIN dbo.UserAccount u ON u.user_id = c.client_id
       WHERE p.freelancer_id = @me
       ORDER BY p.submitted_at DESC`, { me: req.session.user.id });
    res.render('proposals-mine', { title: 'My proposals', proposals });
  } catch (err) { next(err); }
});

router.post('/:id/withdraw', requireRole('freelancer'), async (req, res, next) => {
  try {
    const rows = await query(
      `UPDATE dbo.Proposal SET proposal_status = 'WITHDRAWN'
       WHERE proposal_id = @id AND freelancer_id = @me AND proposal_status IN ('SUBMITTED', 'UNDER_REVIEW');
       SELECT @@ROWCOUNT AS n;`,
      { id: parseInt(req.params.id, 10), me: req.session.user.id });
    req.session.flash = rows[0].n
      ? { type: 'success', text: 'Proposal withdrawn.' }
      : { type: 'error', text: 'That proposal can not be withdrawn now.' };
    res.redirect('/proposals/mine');
  } catch (err) { next(err); }
});

// client - received proposals

router.get('/received', requireRole('client'), async (req, res, next) => {
  try {
    const me = req.session.user.id;
    const projectId = parseInt(req.query.project, 10) || null;

    const projects = await query(
      `SELECT project_id, project_title, project_status FROM dbo.Project
       WHERE client_id = @me ORDER BY posted_at DESC`, { me });

    const proposals = await query(
      `SELECT p.proposal_id, p.cover_letter, p.proposed_amount, p.estimated_days, p.proposal_status, p.submitted_at,
              pr.project_id, pr.project_title, pr.project_status,
              f.freelancer_id, f.display_name, f.professional_title,
              dbo.fn_FreelancerAverageRating(f.freelancer_id) AS avg_rating,
              (SELECT COUNT(*) FROM dbo.Assignment a JOIN dbo.Proposal p2 ON p2.proposal_id = a.proposal_id
                WHERE p2.project_id = pr.project_id AND a.assignment_status <> 'CANCELLED') AS assigned
       FROM dbo.Proposal p
       JOIN dbo.Project pr ON pr.project_id = p.project_id
       JOIN dbo.Freelancer f ON f.freelancer_id = p.freelancer_id
       WHERE pr.client_id = @me AND (@project IS NULL OR pr.project_id = @project)
       ORDER BY CASE WHEN p.proposal_status IN ('SUBMITTED', 'UNDER_REVIEW') THEN 0 ELSE 1 END, p.submitted_at DESC`,
      { me, project: projectId });

    res.render('proposals-received', { title: 'Proposals', projects, proposals, selectedProject: projectId });
  } catch (err) { next(err); }
});

// only the client's own proposals that are still waiting
async function waitingProposal(proposalId, clientId) {
  const rows = await query(
    `SELECT p.proposal_id, p.proposed_amount, p.estimated_days, pr.project_id, pr.project_title, f.display_name
     FROM dbo.Proposal p
     JOIN dbo.Project pr ON pr.project_id = p.project_id
     JOIN dbo.Freelancer f ON f.freelancer_id = p.freelancer_id
     WHERE p.proposal_id = @id AND pr.client_id = @me AND p.proposal_status IN ('SUBMITTED', 'UNDER_REVIEW')
       AND pr.project_status = 'OPEN'`,
    { id: proposalId, me: clientId });
  return rows[0] || null;
}

router.post('/:id/accept', requireRole('client'), async (req, res, next) => {
  try {
    const p = await waitingProposal(parseInt(req.params.id, 10), req.session.user.id);
    if (!p) {
      req.session.flash = { type: 'error', text: 'That proposal can not be accepted now.' };
      return res.redirect('/proposals/received');
    }

    const taken = await query(
      `SELECT 1 AS x FROM dbo.Assignment a JOIN dbo.Proposal p ON p.proposal_id = a.proposal_id
       WHERE p.project_id = @pid AND a.assignment_status <> 'CANCELLED'`, { pid: p.project_id });
    if (taken.length) {
      req.session.flash = { type: 'error', text: 'This project already has a freelancer.' };
      return res.redirect('/proposals/received?project=' + p.project_id);
    }

    // the assignment trigger updates the project and the other proposals
    await query(
      `INSERT INTO dbo.Assignment (proposal_id, start_date, expected_end_date, agreed_amount)
       VALUES (@id, CAST(GETDATE() AS DATE), DATEADD(DAY, @days, CAST(GETDATE() AS DATE)), @amount)`,
      { id: p.proposal_id, days: p.estimated_days, amount: Number(p.proposed_amount) });

    req.session.flash = { type: 'success', text: `${p.display_name} is now assigned to "${p.project_title}". The project is in progress.` };
    res.redirect('/tracking');
  } catch (err) { next(err); }
});

router.post('/:id/reject', requireRole('client'), async (req, res, next) => {
  try {
    const p = await waitingProposal(parseInt(req.params.id, 10), req.session.user.id);
    if (!p) {
      req.session.flash = { type: 'error', text: 'That proposal can not be rejected now.' };
      return res.redirect('/proposals/received');
    }
    await query(`UPDATE dbo.Proposal SET proposal_status = 'REJECTED' WHERE proposal_id = @id`, { id: p.proposal_id });
    req.session.flash = { type: 'success', text: `Proposal from ${p.display_name} rejected.` };
    res.redirect('/proposals/received?project=' + p.project_id);
  } catch (err) { next(err); }
});

module.exports = router;
