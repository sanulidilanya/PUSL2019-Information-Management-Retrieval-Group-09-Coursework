// sets every user's password to Demo@1234 (or the one you pass in)
// npm run seed:passwords   or   node tools/reset_demo_passwords.js MyPass#1
// local db only!
require('dotenv').config();
const bcrypt = require('bcryptjs');
const { query, getPool } = require('../config/db');

(async () => {
  const password = process.argv[2] || 'Demo@1234';
  const hash = await bcrypt.hash(password, 10);
  await query('UPDATE dbo.UserAccount SET password_hash = @hash', { hash });
  console.log(`All UserAccount passwords are now: ${password}`);
  await (await getPool()).close();
})().catch((err) => { console.error('Failed:', err.message); process.exit(1); });
