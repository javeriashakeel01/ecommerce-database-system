const { Pool } = require('pg');
require('dotenv').config();

const pool = new Pool({
  host: process.env.DB_HOST || 'localhost',
  port: Number(process.env.DB_PORT) || 5432,
  database: process.env.DB_NAME || 'ecommerce_db',
  user: process.env.DB_USER || 'postgres',
  password: process.env.DB_PASSWORD !== undefined ? process.env.DB_PASSWORD : '',
  max: 10,
  idleTimeoutMillis: 30000,
  connectionTimeoutMillis: 5000,
});

pool.on('error', (err) => {
  console.error('Unexpected PostgreSQL pool error:', err.message);
});

async function query(text, params) {
  return pool.query(text, params);
}

/**
 * Convert PostgreSQL errors into clean HTTP status codes & user-friendly messages.
 */
function mapDbError(err) {
  if (!err) {
    return { status: 500, message: 'Unexpected server error.' };
  }

  // Custom RAISE EXCEPTION from functions/procedures/triggers
  if (err.code === 'P0001') {
    return { status: 400, message: err.message };
  }
  // Unique constraint violation
  if (err.code === '23505') {
    if (err.constraint && err.constraint.includes('email')) {
      return { status: 409, message: 'An account with this email already exists.' };
    }
    if (err.constraint && err.constraint.includes('sku')) {
      return { status: 409, message: 'A product with this SKU already exists.' };
    }
    if (err.constraint && err.constraint.includes('category_name')) {
      return { status: 409, message: 'A category with this name already exists.' };
    }
    return { status: 409, message: 'Duplicate record already exists.' };
  }
  // Foreign key violation
  if (err.code === '23503') {
    return { status: 400, message: 'Referenced record exists or is invalid. Cannot complete this operation.' };
  }
  // Check constraint violation
  if (err.code === '23514') {
    return { status: 400, message: 'Input value violates database validation rules.' };
  }
  // Invalid integer/numeric syntax
  if (err.code === '22P02') {
    return { status: 400, message: 'Invalid ID or input format.' };
  }

  console.error('Database error:', err.code, err.message);
  return { status: 500, message: 'Database error occurred. Please try again.' };
}

module.exports = { pool, query, mapDbError };
