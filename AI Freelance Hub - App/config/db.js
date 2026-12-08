require('dotenv').config();
const sql = require('mssql');

const config = {
  server: process.env.DB_SERVER || 'localhost',
  database: process.env.DB_NAME,
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  options: {
    encrypt: false,
    trustServerCertificate: true,
    ...(process.env.DB_INSTANCE ? { instanceName: process.env.DB_INSTANCE } : {}),
  },
  pool: { max: 10, min: 0, idleTimeoutMillis: 30000 },
};
// named instance (SQLEXPRESS) doesn't need a port
if (!process.env.DB_INSTANCE && process.env.DB_PORT) {
  config.port = parseInt(process.env.DB_PORT, 10);
}

let poolPromise = null;

function getPool() {
  if (!poolPromise) {
    poolPromise = new sql.ConnectionPool(config).connect().catch((err) => {
      poolPromise = null;
      throw err;
    });
  }
  return poolPromise;
}

// usage: query('SELECT * FROM dbo.AISkill WHERE skill_id = @id', { id: 3 })
// always use @params, don't put user input straight into the sql string
async function query(text, params = {}, tx = null) {
  const request = tx ? new sql.Request(tx) : (await getPool()).request();
  for (const [name, value] of Object.entries(params)) {
    request.input(name, value);
  }
  const result = await request.query(text);
  return result.recordset || [];
}

async function withTransaction(work) {
  const tx = new sql.Transaction(await getPool());
  await tx.begin();
  try {
    const result = await work(tx);
    await tx.commit();
    return result;
  } catch (err) {
    try { await tx.rollback(); } catch (e) { }
    throw err;
  }
}

// 2627/2601 = duplicate key, 547 = check or foreign key error
const isDuplicateKey = (err) => err && (err.number === 2627 || err.number === 2601);
const isConstraintError = (err) => err && (err.number === 547);

module.exports = { sql, getPool, query, withTransaction, isDuplicateKey, isConstraintError };
