const express = require('express');
const app = express();
const projectRoutes = require('./routes/projects');

app.set('view engine', 'ejs');
app.use(express.urlencoded({ extended: true }));
app.use(express.static('public'));

app.use((req, res, next) => {
    req.session = { user: { id: 1, role: 'client', name: 'NovaTech AI Solutions' } };
    res.locals.currentUser = req.session.user;
    res.locals.fmtDate = (d) => d ? new Date(d).toLocaleDateString('en-GB', { day: '2-digit', month: 'short', year: 'numeric' }) : '';
    res.locals.money = res.locals.fmtMoney = (n) => n != null ? '$' + Number(n).toLocaleString('en-US', { minimumFractionDigits: 2, maximumFractionDigits: 2 }) : '';
    next();
});

app.get('/', (req, res) => res.redirect('/projects'));
app.use('/projects', projectRoutes);

app.listen(3000, () => {
    console.log('Server running on http://localhost:3000/projects');
});

