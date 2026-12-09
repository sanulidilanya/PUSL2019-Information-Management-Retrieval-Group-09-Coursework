const express = require('express');
const { query, withTransaction, isConstraintError } = require('../config/db');
const { AVAILABILITY } = require('../config/constants');
const { requireRole } = require('../middleware/auth');
const { clean, isPhone, isUrl, isMoney, num, orNull } = require('../utils/validate');

const router = express.Router();
router.use(requireRole('freelancer', 'client'));

async function loadProfile(user) {
  const base = (await query(
    'SELECT user_id, email, f_name, l_name, phone_number, created_at FROM dbo.UserAccount WHERE user_id = @id', { id: user.id }))[0];

  if (user.role === 'freelancer') {
    const f = (await query(
      `SELECT display_name, professional_title, biography, hourly_rate, portfolio_url, availability_status
       FROM dbo.Freelancer WHERE freelancer_id = @id`, { id: user.id }))[0];
    const skills = await query(
      `SELECT s.skill_name, fs.proficiency_level, fs.years_experience
       FROM dbo.FreelancerSkill fs JOIN dbo.AISkill s ON s.skill_id = fs.skill_id
       WHERE fs.freelancer_id = @id ORDER BY s.skill_name`, { id: user.id });
    const services = await query(
      `SELECT sv.service_name, fsv.base_rate
       FROM dbo.FreelancerService fsv JOIN dbo.AIService sv ON sv.service_id = fsv.service_id
       WHERE fsv.freelancer_id = @id ORDER BY sv.service_name`, { id: user.id });
    return { base, form: { ...base, ...f }, skills, services };
  }
  const c = (await query(
    'SELECT client_type, organization_name, website_url FROM dbo.Client WHERE client_id = @id', { id: user.id }))[0];
  return { base, form: { ...base, ...c } };
}

async function render(req, res, overrides = {}) {
  const user = req.session.user;
  const data = await loadProfile(user);
  const view = user.role === 'freelancer' ? 'profile-freelancer' : 'profile-client';
  // keep what the user typed if validation failed
  res.render(view, { title: 'My profile', errors: [], AVAILABILITY, ...data, ...overrides, form: { ...data.form, ...(overrides.form || {}) } });
}

router.get('/', async (req, res, next) => { try { await render(req, res); } catch (e) { next(e); } });

router.post('/', async (req, res, next) => {
  const user = req.session.user;
  const b = req.body;
  const form = { f_name: clean(b.f_name), l_name: clean(b.l_name), phone_number: clean(b.phone_number) };
  const errors = [];

  if (!form.f_name || !form.l_name) errors.push('First and last name are required.');
  if (form.phone_number && !isPhone(form.phone_number)) errors.push('Enter a valid phone number (9-15 digits, optional leading +).');

  if (user.role === 'freelancer') {
    Object.assign(form, {
      display_name: clean(b.display_name), professional_title: clean(b.professional_title), biography: clean(b.biography),
      hourly_rate: clean(b.hourly_rate), portfolio_url: clean(b.portfolio_url), availability_status: b.availability_status,
    });
    if (!form.display_name) errors.push('Display name is required.');
    if (!form.professional_title) errors.push('Professional title is required.');
    if (!isMoney(form.hourly_rate)) errors.push('Hourly rate must be a number such as 25 or 25.50.');
    if (form.portfolio_url && !isUrl(form.portfolio_url)) errors.push('Portfolio URL must start with http:// or https://');
    if (!AVAILABILITY.includes(form.availability_status)) errors.push('Choose a valid availability status.');
    if (form.biography.length > 1000) errors.push('Biography must be 1000 characters or fewer.');
  } else {
    Object.assign(form, { client_type: b.client_type, organization_name: clean(b.organization_name), website_url: clean(b.website_url) });
    if (!['Individual', 'Organization'].includes(form.client_type)) errors.push('Choose a client type.');
    if (form.client_type === 'Organization' && !form.organization_name) errors.push('Organization name is required for organization clients.');
    if (form.website_url && !isUrl(form.website_url)) errors.push('Website must start with http:// or https://');
  }

  try {
    if (errors.length) {
      res.status(400);
      return await render(req, res, { errors, form });
    }

    await withTransaction(async (tx) => {
      await query('UPDATE dbo.UserAccount SET f_name=@f, l_name=@l, phone_number=@p WHERE user_id=@id',
        { f: form.f_name, l: form.l_name, p: orNull(form.phone_number), id: user.id }, tx);

      if (user.role === 'freelancer') {
        await query(
          `UPDATE dbo.Freelancer SET display_name=@d, professional_title=@t, biography=@bio,
                  hourly_rate=@rate, portfolio_url=@url, availability_status=@s
           WHERE freelancer_id=@id`,
          { d: form.display_name, t: form.professional_title, bio: orNull(form.biography), rate: num(form.hourly_rate),
            url: orNull(form.portfolio_url), s: form.availability_status, id: user.id }, tx);
      } else {
        const isOrg = form.client_type === 'Organization';
        await query('UPDATE dbo.Client SET client_type=@t, organization_name=@o, website_url=@w WHERE client_id=@id',
          { t: form.client_type, o: isOrg ? form.organization_name : null, w: isOrg ? orNull(form.website_url) : null, id: user.id }, tx);
      }
    });

    req.session.user.name = form.f_name;
    req.session.flash = { type: 'success', text: 'Profile updated.' };
    res.redirect('/profile');
  } catch (err) {
    if (isConstraintError(err)) return render(req, res, { errors: ['One of the values is not allowed by the database rules.'], form }).catch(next);
    next(err);
  }
});

module.exports = router;
