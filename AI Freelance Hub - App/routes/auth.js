const express = require('express');
const bcrypt = require('bcryptjs');
const { query, withTransaction, isDuplicateKey } = require('../config/db');
const { AVAILABILITY } = require('../config/constants');
const { clean, isEmail, isPhone, isUrl, isMoney, num, orNull } = require('../utils/validate');

const router = express.Router();

router.get('/register', (req, res) => {
  res.render('register', { title: 'Register', errors: [], form: { role: 'freelancer', client_type: 'Individual' } });
});

router.post('/register', async (req, res, next) => {
  const b = req.body;
  const form = {
    role: b.role, email: clean(b.email), f_name: clean(b.f_name), l_name: clean(b.l_name),
    phone_number: clean(b.phone_number), display_name: clean(b.display_name),
    professional_title: clean(b.professional_title), hourly_rate: clean(b.hourly_rate),
    client_type: b.client_type, organization_name: clean(b.organization_name), website_url: clean(b.website_url),
  };
  const errors = [];

  if (!['freelancer', 'client'].includes(form.role)) errors.push('Choose whether you are a freelancer or a client.');
  if (!isEmail(form.email)) errors.push('Enter a valid email address.');
  if (!form.f_name || !form.l_name) errors.push('First and last name are required.');
  if (form.phone_number && !isPhone(form.phone_number)) errors.push('Enter a valid phone number (9-15 digits, optional leading +).');
  if (!b.password || b.password.length < 8) errors.push('Password must be at least 8 characters.');
  if (b.password !== b.confirm_password) errors.push('Passwords do not match.');

  if (form.role === 'freelancer') {
    if (!form.display_name) errors.push('Display name is required.');
    if (!form.professional_title) errors.push('Professional title is required.');
    if (!isMoney(form.hourly_rate)) errors.push('Hourly rate must be a number such as 25 or 25.50.');
  } else if (form.role === 'client') {
    if (!['Individual', 'Organization'].includes(form.client_type)) errors.push('Choose a client type.');
    if (form.client_type === 'Organization' && !form.organization_name) errors.push('Organization name is required for organization clients.');
    if (form.website_url && !isUrl(form.website_url)) errors.push('Website must start with http:// or https://');
  }
  if (errors.length) return res.status(400).render('register', { title: 'Register', errors, form });

  try {
    const hash = await bcrypt.hash(b.password, 10);

    // user account and freelancer/client row go in together
    await withTransaction(async (tx) => {
      const created = await query(
        `INSERT INTO dbo.UserAccount (email, password_hash, f_name, l_name, phone_number, created_at)
         OUTPUT INSERTED.user_id
         VALUES (@email, @hash, @f_name, @l_name, @phone, SYSDATETIME())`,
        { email: form.email, hash, f_name: form.f_name, l_name: form.l_name, phone: orNull(form.phone_number) }, tx);
      const userId = created[0].user_id;

      if (form.role === 'freelancer') {
        await query(
          `INSERT INTO dbo.Freelancer (freelancer_id, display_name, professional_title, biography, hourly_rate, portfolio_url, availability_status)
           VALUES (@id, @display, @title, NULL, @rate, NULL, @status)`,
          { id: userId, display: form.display_name, title: form.professional_title, rate: num(form.hourly_rate), status: AVAILABILITY[0] }, tx);
      } else {
        // individual clients can't have org name or website (check constraint)
        const isOrg = form.client_type === 'Organization';
        await query(
          `INSERT INTO dbo.Client (client_id, client_type, organization_name, website_url)
           VALUES (@id, @type, @org, @site)`,
          { id: userId, type: form.client_type, org: isOrg ? form.organization_name : null, site: isOrg ? orNull(form.website_url) : null }, tx);
      }
    });

    req.session.flash = { type: 'success', text: 'Account created! You can now log in.' };
    res.redirect('/login');
  } catch (err) {
    if (isDuplicateKey(err)) {
      return res.status(409).render('register', { title: 'Register', errors: ['That email is already registered.'], form });
    }
    next(err);
  }
});

router.get('/login', (req, res) => res.render('login', { title: 'Log in', errors: [], email: '' }));

router.post('/login', async (req, res, next) => {
  const email = clean(req.body.email);
  const password = req.body.password || '';
  const fail = () => res.status(401).render('login', { title: 'Log in', errors: ['Invalid email or password.'], email });

  try {
    if (!isEmail(email) || !password) return fail();

    const users = await query('SELECT user_id, email, password_hash, f_name, l_name FROM dbo.UserAccount WHERE email = @email', { email });
    const user = users[0];
    if (!user || !(await bcrypt.compare(password, user.password_hash))) return fail();

    const roles = await query(
      `SELECT 'freelancer' AS role FROM dbo.Freelancer WHERE freelancer_id = @id
       UNION ALL
       SELECT 'client' FROM dbo.Client WHERE client_id = @id
       UNION ALL
       SELECT 'admin' FROM dbo.Admin WHERE admin_id = @id
       UNION ALL
       SELECT 'manager' FROM dbo.Manager WHERE manager_id = @id`, { id: user.user_id });
    if (!roles.length) {
      return res.status(403).render('login', { title: 'Log in', errors: ['This account has no role yet. Contact an administrator.'], email });
    }
    const role = roles[0].role;

    req.session.regenerate((err) => {
      if (err) return next(err);
      req.session.user = { id: user.user_id, name: user.f_name, email: user.email, role };
      req.session.flash = { type: 'success', text: `Welcome back, ${user.f_name}!` };
      // admins and managers don't have a profile page, send them home
      res.redirect(role === 'freelancer' || role === 'client' ? '/profile' : '/');
    });
  } catch (err) { next(err); }
});

router.post('/logout', (req, res) => {
  req.session.destroy(() => res.redirect('/'));
});

module.exports = router;
