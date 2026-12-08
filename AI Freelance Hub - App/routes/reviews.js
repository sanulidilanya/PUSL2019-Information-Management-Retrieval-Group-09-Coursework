const express = require('express');
const { query, isDuplicateKey } = require('../config/db');
const { requireRole } = require('../middleware/auth');
const { clean } = require('../utils/validate');

const router = express.Router();
router.use(requireRole('client', 'freelancer', 'admin', 'manager'));

// finished work this user can still review
async function toReview(user) {
  if (user.role !== 'client' && user.role !== 'freelancer') return [];
  return query(
    `SELECT a.assignment_id, pr.project_title, f.freelancer_id, f.display_name, pr.client_id,
            ISNULL(c.organization_name, u.f_name + ' ' + u.l_name) AS client_name
     FROM dbo.Assignment a
     JOIN dbo.Proposal p ON p.proposal_id = a.proposal_id
     JOIN dbo.Project pr ON pr.project_id = p.project_id
     JOIN dbo.Freelancer f ON f.freelancer_id = p.freelancer_id
     JOIN dbo.Client c ON c.client_id = pr.client_id
     JOIN dbo.UserAccount u ON u.user_id = c.client_id
     WHERE a.assignment_status = 'COMPLETED'
       AND ${user.role === 'client' ? 'pr.client_id = @me' : 'p.freelancer_id = @me'}
       AND NOT EXISTS (SELECT 1 FROM dbo.Review r WHERE r.assignment_id = a.assignment_id AND r.reviewer_user_id = @me)
     ORDER BY a.completed_at DESC`, { me: user.id });
}

router.get('/', async (req, res, next) => {
  try {
    const user = req.session.user;
    const isStaff = user.role === 'admin' || user.role === 'manager';

    const pending = await toReview(user);

    const reviews = await query(
      `SELECT r.review_id, r.rating, r.review_comment, r.reviewed_at, r.review_direction,
              r.reviewer_user_id, r.reviewee_user_id, pr.project_title, f.display_name,
              ISNULL(c.organization_name, u.f_name + ' ' + u.l_name) AS client_name
       FROM dbo.Review r
       JOIN dbo.Assignment a ON a.assignment_id = r.assignment_id
       JOIN dbo.Proposal p ON p.proposal_id = a.proposal_id
       JOIN dbo.Project pr ON pr.project_id = p.project_id
       JOIN dbo.Freelancer f ON f.freelancer_id = p.freelancer_id
       JOIN dbo.Client c ON c.client_id = pr.client_id
       JOIN dbo.UserAccount u ON u.user_id = c.client_id
       WHERE @staff = 1 OR r.reviewer_user_id = @me OR r.reviewee_user_id = @me
       ORDER BY r.reviewed_at DESC`, { me: user.id, staff: isStaff ? 1 : 0 });

    // freelancer ratings from clients, uses Sonal's function
    const ratings = await query(
      `SELECT TOP 10 f.freelancer_id, f.display_name, dbo.fn_FreelancerAverageRating(f.freelancer_id) AS avg_rating,
              (SELECT COUNT(*) FROM dbo.Review r WHERE r.reviewee_user_id = f.freelancer_id
                 AND r.review_direction = 'CLIENT_TO_FREELANCER') AS n
       FROM dbo.Freelancer f
       WHERE dbo.fn_FreelancerAverageRating(f.freelancer_id) IS NOT NULL
       ORDER BY avg_rating DESC, n DESC`);

    const aboutMe = reviews.filter((r) => String(r.reviewee_user_id) === String(user.id));
    const myAverage = aboutMe.length ? aboutMe.reduce((s, r) => s + r.rating, 0) / aboutMe.length : null;

    res.render('reviews', {
      title: 'Reviews', pending, reviews, ratings, aboutMe, myAverage, isStaff, me: String(user.id),
      errors: [], form: { assignment_id: parseInt(req.query.assignment, 10) || null },
    });
  } catch (err) { next(err); }
});

router.post('/', requireRole('client', 'freelancer'), async (req, res, next) => {
  const user = req.session.user;
  const id = parseInt(req.body.assignment_id, 10);
  const rating = parseInt(req.body.rating, 10);
  const comment = clean(req.body.review_comment);

  try {
    const target = (await toReview(user)).find((a) => Number(a.assignment_id) === id);
    let error = null;
    if (!target) error = 'You can only review finished work you were part of, and only once.';
    else if (!(rating >= 1 && rating <= 5)) error = 'Pick a rating from 1 to 5.';
    else if (comment.length > 2000) error = 'Comment must be 2000 characters or fewer.';
    if (error) {
      req.session.flash = { type: 'error', text: error };
      return res.redirect('/reviews');
    }

    const isClient = user.role === 'client';
    await query(
      `INSERT INTO dbo.Review (assignment_id, reviewer_user_id, reviewee_user_id, review_direction, rating, review_comment)
       VALUES (@id, @me, @other, @dir, @rating, @comment)`,
      {
        id, me: user.id, rating, comment: comment || null,
        other: isClient ? target.freelancer_id : target.client_id,
        dir: isClient ? 'CLIENT_TO_FREELANCER' : 'FREELANCER_TO_CLIENT',
      });

    req.session.flash = { type: 'success', text: `Thanks, your review for "${target.project_title}" is saved.` };
    res.redirect('/reviews');
  } catch (err) {
    if (isDuplicateKey(err)) {
      req.session.flash = { type: 'error', text: 'You already reviewed this one.' };
      return res.redirect('/reviews');
    }
    next(err);
  }
});

module.exports = router;
