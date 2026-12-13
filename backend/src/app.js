import express from 'express';
import helmet from 'helmet';

import { corsMiddleware } from './config/cors.config.js';
import authRoutes from './routes/v1/auth.routes.js';
import financeRoutes from './routes/v1/finance.routes.js';
import guestRoutes from './routes/v1/guests.routes.js';
import inventoryRoutes from './routes/v1/inventory.routes.js';
import letterRoutes from './routes/v1/letters.routes.js';
import loanRoutes from './routes/v1/loans.routes.js';
import emergencyRoutes from './routes/v1/emergencies.routes.js';
import agendaRoutes from './routes/v1/agendas.routes.js';
import attendanceRoutes from './routes/v1/attendances.routes.js';
import newsRoutes from './routes/v1/news.routes.js';
import notificationRoutes from './routes/v1/notifications.routes.js';
import aspirationRoutes from './routes/v1/aspirations.routes.js';
import rewardRoutes from './routes/v1/rewards.routes.js';

const app = express();

app.disable('x-powered-by');

app.use(helmet());
app.use(corsMiddleware);

app.use(express.json({ limit: '10kb' }));
app.use(express.urlencoded({
  extended: true,
  limit: '10kb',
}));

app.get('/api/health', (req, res) => {
  return res.status(200).json({
    success: true,
    message: 'SapuLidi API berjalan.',
    version: '1.0.0',
    timestamp: new Date().toISOString(),
  });
});

app.use('/api/v1/auth', authRoutes);
app.use('/api/v1/finance', financeRoutes);
app.use('/api/v1/guests', guestRoutes);
app.use('/api/v1/inventory', inventoryRoutes);
app.use('/api/v1/letters', letterRoutes);
app.use('/api/v1/loans', loanRoutes);
app.use('/api/v1/emergencies', emergencyRoutes);
app.use('/api/v1/events', agendaRoutes);
app.use('/api/v1/attendances', attendanceRoutes);
app.use('/api/v1/news', newsRoutes);
app.use('/api/v1/notifications', notificationRoutes);
app.use('/api/v1/aspirations', aspirationRoutes);
app.use('/api/v1/rewards', rewardRoutes);

app.use((req, res) => {
  return res.status(404).json({
    success: false,
    message: 'Endpoint tidak ditemukan.',
  });
});

app.use((error, req, res, next) => {
  if (res.headersSent) {
    return next(error);
  }

  const statusCode = Number.isInteger(error.statusCode)
    ? error.statusCode
    : 500;

  if (statusCode >= 500) {
    console.error('Application error:', error);
  }

  return res.status(statusCode).json({
    success: false,
    message: statusCode >= 500
      ? 'Terjadi kesalahan pada server.'
      : error.message,
  });
});

export default app;