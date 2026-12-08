const { query } = require('../config/db');

// adds a row to AdminAuditLog, only admins are in the Admin table so others are skipped
async function logAction(user, action, table, id, details) {
  if (!user || user.role !== 'admin') return;
  await query(
    `INSERT INTO dbo.AdminAuditLog (admin_id, action_type, target_table, target_record_id, action_details)
     VALUES (@admin, @action, @tbl, @id, @details)`,
    { admin: user.id, action, tbl: table, id, details: details ? String(details).slice(0, 1000) : null });
}

module.exports = { logAction };
