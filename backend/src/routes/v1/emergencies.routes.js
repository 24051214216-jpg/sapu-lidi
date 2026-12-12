import { Router } from 'express';

import {
  index,
  store,
  updateStatus,
} from '../../controllers/emergency.controller.js';
import { authenticateToken } from '../../middlewares/auth.middleware.js';
import { sosCreateLimiter } from '../../middlewares/rate_limiter.middleware.js';

const router = Router();

// Laporan SOS: semua endpoint membutuhkan login.
router.get('/', authenticateToken, index);
router.post('/', sosCreateLimiter, authenticateToken, store);
router.patch('/:id/status', authenticateToken, updateStatus);

export default router;
