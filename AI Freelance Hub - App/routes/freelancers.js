const express = require('express');
const { query } = require('../config/db');

const router = express.Router();

router.get('/', async (req, res, next) => {
  try {
    const skillId = parseInt(req.query.skill, 10) || null;
    const skills = await query('SELECT skill_id, skill_name FROM dbo.AISkill ORDER BY skill_name');

    const freelancers = await query(
      `SELECT f.freelancer_id, f.display_name, f.professional_title, f.hourly_rate, f.availability_status,
              (SELECT STRING_AGG(s.skill_name, ', ') FROM dbo.FreelancerSkill fs
                 JOIN dbo.AISkill s ON s.skill_id = fs.skill_id WHERE fs.freelancer_id = f.freelancer_id) AS skill_list
       FROM dbo.Freelancer f
       WHERE @skill IS NULL
          OR EXISTS (SELECT 1 FROM dbo.FreelancerSkill x WHERE x.freelancer_id = f.freelancer_id AND x.skill_id = @skill)
       ORDER BY f.display_name`, { skill: skillId });

    res.render('freelancers', { title: 'Freelancers', freelancers, skills, selectedSkill: skillId });
  } catch (err) { next(err); }
});

router.get('/:id', async (req, res, next) => {
  try {
    const id = parseInt(req.params.id, 10);
    if (!Number.isInteger(id)) return res.status(404).render('error', { title: 'Not found', message: 'Freelancer not found.' });

    const f = (await query(
      `SELECT freelancer_id, display_name, professional_title, biography, hourly_rate, portfolio_url, availability_status
       FROM dbo.Freelancer WHERE freelancer_id = @id`, { id }))[0];
    if (!f) return res.status(404).render('error', { title: 'Not found', message: 'Freelancer not found.' });

    const skills = await query(
      `SELECT s.skill_name, c.category_name, fs.proficiency_level, fs.years_experience
       FROM dbo.FreelancerSkill fs JOIN dbo.AISkill s ON s.skill_id = fs.skill_id
       JOIN dbo.AICategory c ON c.category_id = s.category_id
       WHERE fs.freelancer_id = @id ORDER BY s.skill_name`, { id });
    const services = await query(
      `SELECT sv.service_name, fsv.base_rate
       FROM dbo.FreelancerService fsv JOIN dbo.AIService sv ON sv.service_id = fsv.service_id
       WHERE fsv.freelancer_id = @id ORDER BY sv.service_name`, { id });

    const reviews = await query(
      `SELECT TOP 5 r.rating, r.review_comment, r.reviewed_at, pr.project_title,
              ISNULL(c.organization_name, u.f_name + ' ' + u.l_name) AS client_name
       FROM dbo.Review r
       JOIN dbo.Assignment a ON a.assignment_id = r.assignment_id
       JOIN dbo.Proposal p ON p.proposal_id = a.proposal_id
       JOIN dbo.Project pr ON pr.project_id = p.project_id
       JOIN dbo.Client c ON c.client_id = pr.client_id
       JOIN dbo.UserAccount u ON u.user_id = c.client_id
       WHERE r.reviewee_user_id = @id AND r.review_direction = 'CLIENT_TO_FREELANCER'
       ORDER BY r.reviewed_at DESC`, { id });
    const rating = (await query('SELECT dbo.fn_FreelancerAverageRating(@id) AS avg_rating', { id }))[0].avg_rating;

    res.render('freelancer-detail', { title: f.display_name, f, skills, services, reviews, rating });
  } catch (err) { next(err); }
});

module.exports = router;
