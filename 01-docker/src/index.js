const express = require('express');
const mysql = require('mysql2/promise');

const app = express();
const PORT = process.env.PORT || 3000;

// Middleware
app.use(express.json());

// Database connection pool
let pool = null;

const initDatabase = async () => {
  try {
    pool = mysql.createPool({
      host: process.env.DATABASE_HOST || 'localhost',
      port: process.env.DATABASE_PORT || 3306,
      user: process.env.DATABASE_USER || 'root',
      password: process.env.DATABASE_PASSWORD || 'password',
      database: process.env.DATABASE_NAME || 'myapp',
      waitForConnections: true,
      connectionLimit: 10,
      queueLimit: 0,
      connectTimeout: 10000
    });

    console.log('Database pool created');
  } catch (error) {
    console.error('Database connection error:', error.message);
  }
};

// Health check endpoint - verifica se a aplicação está rodando
app.get('/health', (req, res) => {
  res.status(200).json({
    status: 'healthy',
    timestamp: new Date().toISOString(),
    uptime: process.uptime()
  });
});

// Readiness check - verifica se a aplicação está pronta para receber tráfego
app.get('/ready', async (req, res) => {
  try {
    if (pool) {
      await pool.query('SELECT 1');
      res.status(200).json({
        status: 'ready',
        database: 'connected',
        timestamp: new Date().toISOString()
      });
    } else {
      res.status(503).json({
        status: 'not ready',
        database: 'not initialized',
        timestamp: new Date().toISOString()
      });
    }
  } catch (error) {
    res.status(503).json({
      status: 'not ready',
      database: 'disconnected',
      error: error.message,
      timestamp: new Date().toISOString()
    });
  }
});

// Root endpoint
app.get('/', (req, res) => {
  res.json({
    message: 'API Node.js - Desafio DevOps Pleno',
    version: '1.0.0',
    endpoints: {
      health: '/health',
      ready: '/ready',
      info: '/info',
      users: '/users'
    }
  });
});

// Info endpoint
app.get('/info', (req, res) => {
  res.json({
    nodejs: process.version,
    platform: process.platform,
    arch: process.arch,
    environment: process.env.NODE_ENV || 'development',
    memory: process.memoryUsage(),
    uptime: process.uptime()
  });
});

// Example users endpoint
app.get('/users', async (req, res) => {
  try {
    if (!pool) {
      return res.status(503).json({
        error: 'Database not initialized'
      });
    }

    const [rows] = await pool.query('SELECT 1 as id, "John Doe" as name UNION SELECT 2, "Jane Smith"');

    res.json({
      users: rows,
      count: rows.length
    });
  } catch (error) {
    res.status(500).json({
      error: 'Database query failed',
      message: error.message
    });
  }
});

// 404 handler
app.use((req, res) => {
  res.status(404).json({
    error: 'Not Found',
    path: req.path
  });
});

// Error handler
app.use((err, req, res, next) => {
  console.error('Error:', err);
  res.status(500).json({
    error: 'Internal Server Error',
    message: err.message
  });
});

// Graceful shutdown
const gracefulShutdown = async () => {
  console.log('\nShutdown signal received. Closing server...');

  if (pool) {
    await pool.end();
    console.log('Database pool closed');
  }

  process.exit(0);
};

process.on('SIGTERM', gracefulShutdown);
process.on('SIGINT', gracefulShutdown);

// Start server
const startServer = async () => {
  await initDatabase();

  app.listen(PORT, '0.0.0.0', () => {
    console.log(`Server running on port ${PORT}`);
    console.log(`Environment: ${process.env.NODE_ENV || 'development'}`);
    console.log(`Health check: http://localhost:${PORT}/health`);
    console.log(`Ready check: http://localhost:${PORT}/ready`);
  });
};

startServer().catch(error => {
  console.error('Failed to start server:', error);
  process.exit(1);
});
