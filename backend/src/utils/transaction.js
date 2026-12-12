import { pool } from '../config/database.js';

/**
 * Menjalankan beberapa query dalam satu transaksi. Callback menerima client
 * yang sama sehingga SELECT ... FOR UPDATE benar-benar mengunci baris.
 */
export async function withTransaction(callback) {
  const client = await pool.connect();

  try {
    await client.query('BEGIN');
    const result = await callback(client);
    await client.query('COMMIT');
    return result;
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }
}
