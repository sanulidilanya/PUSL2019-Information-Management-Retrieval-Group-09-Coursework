require('dotenv').config();
const path = require('path');
const express = require('express');
const session = require('express-session');

const app = express();

app.set('view engine', 'ejs');
app.set('views', path.join(__dirname, 'views'));

app.use(express.urlencoded({ extended: false }));
app.use(express.static(path.join(__dirname, 'public')));
app.use(session({
  secret: process.env.SESSION_SECRET || 'dev-only-secret',
  resave: false,
  saveUninitialized: false,
  cookie: { httpOnly: true, sameSite: 'lax', maxAge: 2 * 60 * 60 * 1000 },
}));

// these are available in every view
app.use((req, res, next) => {
  res.locals.currentUser = req.session.user || null;
  res.locals.flash = req.session.flash || null;
  delete req.session.flash;
  res.locals.title = 'Home';
  res.locals.path = req.path;
  res.locals.fmtDate = (d) => (d ? new Date(d).toISOString().slice(0, 10) : '-');
  res.locals.money = (v) => (v == null ? '-' : 'Rs. ' + Number(v).toLocaleString('en-US', { minimumFractionDigits: Number(v) % 1 ? 2 : 0, maximumFractionDigits: 2 }));
  next();
});

app.get('/', (req, res) => res.render('index'));

// routes - other members add theirs here
app.use('/', require('./routes/auth'));
app.use('/profile', require('./routes/profile'));
app.use('/skills', require('./routes/skills'));
app.use('/services', require('./routes/services'));
app.use('/freelancers', require('./routes/freelancers'));
app.use('/projects', require('./routes/projects'));
app.use('/proposals', require('./routes/proposals'));
app.use('/tracking', require('./routes/tracking'));
app.use('/payments', require('./routes/payments'));
app.use('/reviews', require('./routes/reviews'));
app.use('/dashboard', require('./routes/dashboard'));
app.use('/disputes', require('./routes/disputes'));
app.use('/audit', require('./routes/audit'));
app.use('/admins', require('./routes/admins'));

app.use((req, res) => res.status(404).render('error', { title: 'Not found', message: 'Page not found.' }));

app.use((err, req, res, next) => {
  console.error(err);
  // show the real error while we're testing locally
  const msg = process.env.NODE_ENV === 'production' ? 'Something went wrong. Please try again.' : 'Something went wrong: ' + err.message;
  res.status(500).render('error', { title: 'Error', message: msg });
});

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => console.log(`AI Freelance Hub running at http://localhost:${PORT}`));
