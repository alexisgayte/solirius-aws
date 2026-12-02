const sql = require('mssql');
const { SecretsManagerClient, GetSecretValueCommand } = require('@aws-sdk/client-secrets-manager');
const http = require('node:http');

let databaseConfigPromise;

exports.handler = async (event) => {
  const path = event.rawPath || event.path || '/';

  if (path === '/health') {
    let database = 'not-connected';
    let pool;

    try {
      pool = await sql.connect(await databaseConfig());
      const result = await pool.request().query('SELECT 1 AS value');
      database = result.recordset[0].value === 1 ? 'connected' : 'unexpected-response';
    } catch (error) {
      database = 'error';
      console.error('Database health check failed', {
        message: error.message,
        code: error.code,
      });
    } finally {
      if (pool) await pool.close();
    }

    return json(200, {
      status: 'ok',
      database,
      service: 'node-web-api',
    });
  }

  if (path === '/db') {
    try {
      const pool = await sql.connect(await databaseConfig());
      const result = await pool.request().query('SELECT @@VERSION AS version');
      await pool.close();
      return json(200, { version: result.recordset[0].version });
    } catch (error) {
      console.error('Database query failed', { message: error.message, code: error.code });
      return json(503, { error: 'Database unavailable' });
    }
  }

  return json(200, {
    message: 'Node.js Web API is running',
    endpoints: ['/health', '/db'],
  });
};

async function databaseConfig() {
  if (!databaseConfigPromise) {
    databaseConfigPromise = loadDatabaseConfig();
  }

  return databaseConfigPromise;
}

async function loadDatabaseConfig() {
  const secrets = new SecretsManagerClient({});
  const secret = await secrets.send(new GetSecretValueCommand({
    SecretId: process.env.DB_SECRET_ARN,
  }));
  const values = JSON.parse(secret.SecretString);
  const server = process.env.DB_HOST || values.host;

  if (!server) {
    throw new Error('Database host is not configured');
  }

  return {
    server,
    port: Number(process.env.DB_PORT || values.port || 1433),
    database: process.env.DB_NAME || 'master',
    user: values.username,
    password: values.password,
    options: {
      encrypt: true,
      trustServerCertificate: true,
    },
  };
}

function json(statusCode, body) {
  return {
    statusCode,
    headers: {
      'content-type': 'application/json',
    },
    body: JSON.stringify(body),
  };
}

if (require.main === module) {
  const port = Number(process.env.PORT || 3000);
  const host = process.env.HOST || '127.0.0.1';

  http.createServer(async (request, response) => {
    try {
      const result = await exports.handler({ rawPath: new URL(request.url, 'http://localhost').pathname });
      response.writeHead(result.statusCode, result.headers);
      response.end(result.body);
    } catch (error) {
      console.error('Request failed', { message: error.message, code: error.code });
      response.writeHead(500, { 'content-type': 'application/json' });
      response.end(JSON.stringify({ error: 'Internal server error' }));
    }
  }).listen(port, host, () => {
    console.log(`Node.js Web API listening at http://${host}:${port}`);
  });
}
