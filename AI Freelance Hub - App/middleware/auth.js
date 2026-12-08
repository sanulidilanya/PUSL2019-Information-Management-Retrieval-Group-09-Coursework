function requireLogin(req, res, next) {
  if (!req.session.user) {
    req.session.flash = { type: 'error', text: 'Please log in to continue.' };
    return res.redirect('/login');
  }
  next();
}

// requireRole('freelancer') or requireRole('admin', 'manager')
function requireRole(...roles) {
  return (req, res, next) => {
    if (!req.session.user) {
      req.session.flash = { type: 'error', text: 'Please log in to continue.' };
      return res.redirect('/login');
    }
    if (!roles.includes(req.session.user.role)) {
      return res.status(403).render('error', { title: 'Not allowed', message: 'You do not have access to this page.' });
    }
    next();
  };
}

module.exports = { requireLogin, requireRole };
