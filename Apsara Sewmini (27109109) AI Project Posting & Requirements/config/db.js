const sql = require('mssql');

const config = {
    user: 'nodeuser',
    password: 'Node1234',
    server: 'localhost',
    port: 1433,
    database: 'AIFreelancerPlatform',
    options: { encrypt: false, trustServerCertificate: true }
};

const poolPromise = new sql.ConnectionPool(config)
    .connect()
    .then(pool => {
        console.log('Connected to SQL Server (AIFreelancerPlatform)');
        return pool;
    })
    .catch(err => {
        console.log('Database Connection Failed: ', err);
        throw err;
    });

async function query(text, params = {}) {
    const pool = await poolPromise;
    const req = pool.request();
    for (const [k, v] of Object.entries(params)) {
        req.input(k, v === undefined ? null : v);
    }
    const result = await req.query(text);
    return result.recordset;
}

module.exports = { sql, poolPromise, query };
