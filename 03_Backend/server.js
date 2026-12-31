const path = require('path');
const express = require('express');
const cors = require('cors');
require('dotenv').config();

const { query } = require('./db');
const authRoutes = require('./routes/authRoutes');
const customerRoutes = require('./routes/customerRoutes');
const productRoutes = require('./routes/productRoutes');
const cartRoutes = require('./routes/cartRoutes');
const orderRoutes = require('./routes/orderRoutes');
const adminRoutes = require('./routes/adminRoutes');

const app = express();
const PORT = Number(process.env.PORT) || 3000;
const FRONTEND_DIR = path.resolve(__dirname, '..', '02_Frontend');

// Middleware
app.use(cors());
app.use(express.json({ limit: '1mb' }));

// Health check endpoint
app.get('/api/health', async (_req, res) => {
  try {
    const dbCheck = await query('SELECT current_database() AS db, NOW() AS server_time');
    return res.json({
      status: 'ok',
      database: dbCheck.rows[0].db,
      server_time: dbCheck.rows[0].server_time,
    });
  } catch (err) {
    return res.status(500).json({ status: 'error', message: 'Database connection failed.' });
  }
});

// Mount API routes
app.use('/api/auth', authRoutes);
app.use('/api/customer', customerRoutes);
app.use('/api', productRoutes);
app.use('/api/cart', cartRoutes);
app.use('/api', orderRoutes);
app.use('/api/admin', adminRoutes);

// 404 handler for unknown API routes
app.use('/api/*', (_req, res) => {
  return res.status(404).json({ error: 'API endpoint not found.' });
});

// Serve static frontend files from 02_Frontend/
app.use(express.static(FRONTEND_DIR));

// Fallback to index.html for root
app.get('/', (_req, res) => {
  return res.sendFile(path.join(FRONTEND_DIR, 'index.html'));
});

// Global error handler
app.use((err, _req, res, _next) => {
  console.error('Unhandled server error:', err.message);
  return res.status(500).json({ error: 'Internal server error.' });
});

app.listen(PORT, () => {
  console.log(`Mini E-Commerce server running at http://localhost:${PORT}`);
  console.log(`Serving frontend from: ${FRONTEND_DIR}`);
});
